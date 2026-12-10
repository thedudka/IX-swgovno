local PLUGIN = PLUGIN

PLUGIN.name = "Persistence Modification"
PLUGIN.author = ""
PLUGIN.description = "модификация к сохранению энтити хеликса"

if (SERVER) then
	resource.AddFile("materials/invi.vmt")
	resource.AddFile("materials/invi.vtf")
end

local function serializeColor(color)
	if (!color) then
		return
	end

	return {
		r = color.r,
		g = color.g,
		b = color.b,
		a = color.a
	}
end

local function deserializeColor(data)
	if (!istable(data)) then
		return
	end

	local red = tonumber(data[1] or data.r)
	local green = tonumber(data[2] or data.g)
	local blue = tonumber(data[3] or data.b)
	local alpha = tonumber(data[4] or data.a) or 255

	if (!red or !green or !blue) then
		return
	end

	return Color(
		math.Clamp(red, 0, 255),
		math.Clamp(green, 0, 255),
		math.Clamp(blue, 0, 255),
		math.Clamp(alpha, 0, 255)
	)
end

local function getSavedRenderMode(entity, color)
	local renderMode = entity:GetRenderMode()

	if (color and color.a < 255 and renderMode == RENDERMODE_NORMAL) then
		return RENDERMODE_TRANSALPHA
	end

	return renderMode
end

local function applySavedColor(entity, color, renderMode)
	if (isnumber(renderMode)) then
		entity:SetRenderMode(renderMode)
	elseif (color and color.a < 255) then
		entity:SetRenderMode(RENDERMODE_TRANSALPHA)
	end

	if (color) then
		entity:SetColor(color)
	end
end

local function deserializeTriple(data, firstKey, secondKey, thirdKey)
	if (istable(data)) then
		local first = tonumber(data[firstKey] or data[1])
		local second = tonumber(data[secondKey] or data[2])
		local third = tonumber(data[thirdKey] or data[3])

		if (first and second and third) then
			return first, second, third
		end
	elseif (isstring(data)) then
		data = string.Trim(data)

		local firstCharacter = string.sub(data, 1, 1)
		if (firstCharacter == "[" or firstCharacter == "{") then
			data = string.sub(data, 2)
		end

		local lastCharacter = string.sub(data, -1)
		if (lastCharacter == "]" or lastCharacter == "}") then
			data = string.sub(data, 1, -2)
		end

		local first, second, third = string.match(data, "^%s*(%S+)%s+(%S+)%s+(%S+)%s*$")
		first = tonumber(first)
		second = tonumber(second)
		third = tonumber(third)

		if (first and second and third) then
			return first, second, third
		end
	end
end

local function isSavedNPCTransform(record)
	if (!istable(record)) then
		return false
	end

	local x, y, z
	if (isvector(record.pos)) then
		x, y, z = record.pos.x, record.pos.y, record.pos.z
	else
		x, y, z = deserializeTriple(record.pos, "x", "y", "z")
	end

	local pitch, yaw, roll
	if (isangle(record.angles)) then
		pitch, yaw, roll = record.angles.p, record.angles.y, record.angles.r
	else
		pitch, yaw, roll = deserializeTriple(record.angles, "p", "y", "r")
	end

	return x != nil and y != nil and z != nil and pitch != nil and yaw != nil and roll != nil
end

local function wrapPluginHook(pluginID, hookName, createWrapper)
	local targetPlugin = ix.plugin.list[pluginID]
	local hookTable = HOOKS_CACHE[hookName]
	local original = targetPlugin and hookTable and hookTable[targetPlugin]

	if (!isfunction(original)) then
		ErrorNoHalt(string.format(
			"[core_add] Cannot extend missing plugin hook '%s:%s'.\n",
			pluginID,
			hookName
		))
		return
	end

	local wrapped = createWrapper(original)
	hookTable[targetPlugin] = wrapped
	targetPlugin[hookName] = wrapped
end

if (SERVER) then
	function PLUGIN:OnSavedItemLoaded(items)
		local saveItemsPlugin = ix.plugin.list.saveitems
		if (!saveItemsPlugin) then
			return
		end

		local colors = {}
		for _, record in ipairs(saveItemsPlugin:GetData()) do
			if (istable(record) and record[1]) then
				colors[tonumber(record[1]) or record[1]] = {
					color = deserializeColor(record[5]),
					material = isstring(record[6]) and record[6] or nil,
					renderMode = tonumber(record[7])
				}
			end
		end

		for _, item in ipairs(items or {}) do
			local entity = item.GetEntity and item:GetEntity()
			local saved = colors[item:GetID()]

			if (IsValid(entity) and saved) then
				applySavedColor(entity, saved.color, saved.renderMode)

				if (saved.material != nil) then
					entity:SetMaterial(saved.material)
				end
			end
		end
	end
end

local function installItemColorSave()
	wrapPluginHook("saveitems", "SaveData", function(original)
		return function(targetPlugin, ...)
			original(targetPlugin, ...)

			local records = targetPlugin:GetData()
			local savedData = {}

			for _, entity in ipairs(ents.FindByClass("ix_item")) do
				if (IsValid(entity) and entity.ixItemID) then
					local color = serializeColor(entity:GetColor())
					savedData[entity.ixItemID] = {
						color = color,
						renderMode = getSavedRenderMode(entity, color),
						material = entity:GetMaterial()
					}
				end
			end

			for _, record in ipairs(records) do
				if (istable(record)) then
					local saved = savedData[record[1]]
					if (saved) then
						record[5] = saved.color
						record[6] = saved.material
						record[7] = saved.renderMode
					end
				end
			end

			targetPlugin:SetData(records)
		end
	end)
end

local function installContainerColorSave()
	local containerPlugin = ix.plugin.list.containers
	if (!containerPlugin) then
		ErrorNoHalt("[core_add] Cannot extend missing containers plugin.\n")
		return
	end

	local originalSaveContainer = containerPlugin.SaveContainer
	if (!isfunction(originalSaveContainer)) then
		ErrorNoHalt("[core_add] Cannot extend missing containers:SaveContainer method.\n")
		return
	end

	containerPlugin.SaveContainer = function(targetPlugin, ...)
		originalSaveContainer(targetPlugin, ...)

		local records = targetPlugin:GetData()
		local savedData = {}

		for _, entity in ipairs(ents.FindByClass("ix_container")) do
			if (IsValid(entity) and entity:GetID() > 0) then
				local color = serializeColor(entity:GetColor())
				savedData[entity:GetID()] = {
					color = color,
					renderMode = getSavedRenderMode(entity, color),
					material = entity:GetMaterial()
				}
			end
		end

		for _, record in ipairs(records) do
			if (istable(record)) then
				local saved = savedData[tonumber(record[3]) or record[3]]
				if (saved) then
					record[8] = saved.color
					record[9] = saved.material
					record[10] = saved.renderMode
				end
			end
		end

		targetPlugin:SetData(records)
	end

	wrapPluginHook("containers", "SaveData", function(original)
		return function(targetPlugin, ...)
			local result = original(targetPlugin, ...)

			if (ix.shuttingDown) then
				targetPlugin:SaveContainer()
			end

			return result
		end
	end)

	wrapPluginHook("containers", "LoadData", function(original)
		return function(targetPlugin, ...)
			local savedData = {}

			for _, record in ipairs(targetPlugin:GetData()) do
				if (istable(record)) then
					local inventoryID = tonumber(record[3])
					local color = deserializeColor(record[8])
					local material = isstring(record[9]) and record[9] or nil
					local renderMode = tonumber(record[10])

					if (inventoryID and (color or material != nil or renderMode != nil)) then
						savedData[inventoryID] = {
							color = color,
							material = material,
							renderMode = renderMode
						}
					end
				end
			end

			PLUGIN.containerAppearanceByInventoryID = savedData
			return original(targetPlugin, ...)
		end
	end)

	local storedEntity = scripted_ents.GetStored("ix_container")
	local entityTable = storedEntity and storedEntity.t

	if (!entityTable or !isfunction(entityTable.SetInventory)) then
		ErrorNoHalt("[core_add] Cannot extend ix_container:SetInventory.\n")
		return
	end

	if (entityTable.ixCoreAddColorWrapped) then
		return
	end

	local originalSetInventory = entityTable.SetInventory
	entityTable.SetInventory = function(entity, inventory, ...)
		local result = originalSetInventory(entity, inventory, ...)
		local inventoryID = inventory and inventory:GetID()
		local saved = inventoryID and PLUGIN.containerAppearanceByInventoryID
			and PLUGIN.containerAppearanceByInventoryID[inventoryID]

		if (IsValid(entity) and saved) then
			applySavedColor(entity, saved.color, saved.renderMode)

			if (saved.material != nil) then
				entity:SetMaterial(saved.material)
			end
		end

		return result
	end
	entityTable.ixCoreAddColorWrapped = true
end

local function installVendorColorSave()
	wrapPluginHook("vendor", "SaveData", function(original)
		return function(targetPlugin, ...)
			original(targetPlugin, ...)

			local records = targetPlugin:GetData()
			local entities = ents.FindByClass("ix_vendor")

			for index, record in ipairs(records) do
				local entity = entities[index]
				if (istable(record) and IsValid(entity)) then
					local color = serializeColor(entity:GetColor())
					record.color = color
					record.material = entity:GetMaterial()
					record.renderMode = getSavedRenderMode(entity, color)
				end
			end

			targetPlugin:SetData(records)
		end
	end)

	wrapPluginHook("vendor", "LoadData", function(original)
		return function(targetPlugin, ...)
			local previousEntities = {}
			for _, entity in ipairs(ents.FindByClass("ix_vendor")) do
				previousEntities[entity] = true
			end

			local result = original(targetPlugin, ...)
			local restoredEntities = {}

			for _, entity in ipairs(ents.FindByClass("ix_vendor")) do
				if (!previousEntities[entity]) then
					restoredEntities[#restoredEntities + 1] = entity
				end
			end

			for _, record in ipairs(targetPlugin:GetData()) do
				local color = istable(record) and deserializeColor(record.color)
				local material = istable(record) and isstring(record.material) and record.material
				local renderMode = istable(record) and tonumber(record.renderMode)

				if ((color or material != nil or renderMode != nil) and isvector(record.pos)) then
					local matchIndex
					local nearestDistance = math.huge

					for index, entity in ipairs(restoredEntities) do
						if (IsValid(entity) and entity:GetModel() == record.model) then
							local distance = entity:GetPos():DistToSqr(record.pos)
							if (distance < nearestDistance) then
								matchIndex = index
								nearestDistance = distance
							end
						end
					end

					if (matchIndex and nearestDistance <= 1) then
						local entity = restoredEntities[matchIndex]
						applySavedColor(entity, color, renderMode)

						if (material != nil) then
							entity:SetMaterial(material)
						end

						table.remove(restoredEntities, matchIndex)
					end
				end
			end

			return result
		end
	end)
end

local function installBasicNPCAppearanceSave()
	wrapPluginHook("npc_basic", "SaveData", function(original)
		return function(targetPlugin, ...)
			local result = original(targetPlugin, ...)
			local data = targetPlugin:GetData()

			if (!istable(data) or !istable(data.npcs)) then
				ErrorNoHalt("[core_add] Cannot save ix_npc_basic appearance: npc_basic data is missing its NPC records.\n")
				return result
			end

			local entities = ents.FindByClass("ix_npc_basic")

			for index, record in ipairs(data.npcs) do
				local entity = entities[index]

				if (istable(record) and IsValid(entity)) then
					local color = serializeColor(entity:GetColor())
					record.color = color
					record.material = entity:GetMaterial()
					record.renderMode = getSavedRenderMode(entity, color)
				end
			end

			targetPlugin:SetData(data)
			return result
		end
	end)

	wrapPluginHook("npc_basic", "LoadData", function(original)
		return function(targetPlugin, ...)
			local data = targetPlugin:GetData() or {}
			local records = {}
			local existingEntities = {}

			for _, record in ipairs(istable(data.npcs) and data.npcs or {}) do
				if (isSavedNPCTransform(record)) then
					records[#records + 1] = record
				end
			end

			for _, entity in ipairs(ents.FindByClass("ix_npc_basic")) do
				existingEntities[entity] = true
			end

			local result = original(targetPlugin, ...)
			local restoredEntities = {}

			for _, entity in ipairs(ents.FindByClass("ix_npc_basic")) do
				if (!existingEntities[entity]) then
					restoredEntities[#restoredEntities + 1] = entity
				end
			end

			for index, record in ipairs(records) do
				local entity = restoredEntities[index]
				local color = istable(record) and deserializeColor(record.color)
				local renderMode = istable(record) and tonumber(record.renderMode)

				if (IsValid(entity)) then
					applySavedColor(entity, color, renderMode)

					if (isstring(record.material)) then
						entity:SetMaterial(record.material)
					end

					if (entity:GetNetVar("npcBasicInvisible", false)) then
						entity:ApplyNPCBasicVisibility()
					end
				end
			end

			return result
		end
	end)
end

function PLUGIN:InitializedPlugins()
	if (SERVER) then
		installItemColorSave()
		installContainerColorSave()
		installVendorColorSave()
		installBasicNPCAppearanceSave()
	end
end
