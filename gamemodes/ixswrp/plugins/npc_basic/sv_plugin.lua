local PLUGIN = PLUGIN

local DEFAULT_MODEL = "models/barney.mdl"
local NPC_CLASS = "ix_npc_basic"
local NPC_FACTIONS = {
	hostile = "Hostile",
	neutral = "Neutral",
	friendly = "Friendly"
}

local function deserializeTriple(value, firstKey, secondKey, thirdKey)
	if (istable(value)) then
		local first = tonumber(value[firstKey] or value[1])
		local second = tonumber(value[secondKey] or value[2])
		local third = tonumber(value[thirdKey] or value[3])

		if (first and second and third) then
			return first, second, third
		end
	elseif (isstring(value)) then
		value = string.Trim(value)

		local firstCharacter = string.sub(value, 1, 1)
		if (firstCharacter == "[" or firstCharacter == "{") then
			value = string.sub(value, 2)
		end

		local lastCharacter = string.sub(value, -1)
		if (lastCharacter == "]" or lastCharacter == "}") then
			value = string.sub(value, 1, -2)
		end

		local first, second, third = string.match(value, "^%s*(%S+)%s+(%S+)%s+(%S+)%s*$")
		first = tonumber(first)
		second = tonumber(second)
		third = tonumber(third)

		if (first and second and third) then
			return first, second, third
		end
	end
end

local function deserializePosition(value)
	if (isvector(value)) then
		return value
	end

	local x, y, z = deserializeTriple(value, "x", "y", "z")
	return x and Vector(x, y, z) or nil
end

local function deserializeAngles(value)
	if (isangle(value)) then
		return value
	end

	local pitch, yaw, roll = deserializeTriple(value, "p", "y", "r")
	return pitch and Angle(pitch, yaw, roll) or nil
end

util.AddNetworkString("ixNPCBasicSpeech")
util.AddNetworkString("ixNPCBasicRequestEdit")
util.AddNetworkString("ixNPCBasicOpenEdit")
util.AddNetworkString("ixNPCBasicApplyEdit")
util.AddNetworkString("ixNPCBasicSetSequence")
util.AddNetworkString("ixNPCBasicShowLines")
util.AddNetworkString("ixNPCBasicEditLines")
util.AddNetworkString("ixNPCBasicSaveTemplate")
util.AddNetworkString("ixNPCBasicDeleteTemplate")
util.AddNetworkString("ixNPCBasicTemplatesUpdated")

local function normalizeTemplateName(value)
	local name = string.lower(string.Trim(tostring(value or "")))

	if (#name < 1 or #name > 64 or !name:match("^[%w_%-]+$")) then
		return
	end

	return name
end

local function normalizeLines(lines)
	if (!istable(lines)) then
		return
	end

	local normalized = {}

	for _, line in ipairs(lines) do
		line = string.Trim(tostring(line or ""))

		if (#line > 512) then
			return
		end

		if (line != "") then
			normalized[#normalized + 1] = line

			if (#normalized >= 100) then
				break
			end
		end
	end

	if (#normalized == 0) then
		return
	end

	return normalized
end

local function sendUpdatedTemplates(client)
	net.Start("ixNPCBasicTemplatesUpdated")
		net.WriteTable(PLUGIN.templates or {})
	net.Send(client)
end

function PLUGIN:LoadData()
	local data = self:GetData() or {}
	self.templates = {}

	if (istable(data.templates)) then
		for name, lines in pairs(data.templates) do
			local normalizedName = normalizeTemplateName(name)
			local normalizedLines = normalizeLines(lines)

			if (normalizedName and normalizedLines) then
				self.templates[normalizedName] = normalizedLines
			end
		end
	end

	for _, saved in ipairs(istable(data.npcs) and data.npcs or {}) do
		if (!istable(saved)) then
			continue
		end

		local position = deserializePosition(saved.pos)
		local angles = deserializeAngles(saved.angles)
		if (!position or !angles) then
			ErrorNoHalt("[npc_basic] Skipping saved NPC with invalid position or angles.\n")
			continue
		end

		local model = tostring(saved.model or DEFAULT_MODEL)
		if (!util.IsValidModel(model)) then
			model = DEFAULT_MODEL
		end

		local entity = ents.Create(NPC_CLASS)
		if (!IsValid(entity)) then
			ErrorNoHalt("[npc_basic] Failed to create a saved basic NPC.\n")
			continue
		end

		entity:SetPos(position)
		entity:SetAngles(angles)
		entity:Spawn()

		if (IsValid(entity)) then
			entity:ApplyNPCBasicSettings(
				model,
				tostring(saved.name or "NPC"),
				tostring(saved.template or ""),
				tostring(saved.sequence or ""),
				saved.faction,
				saved.environment,
				saved.visibleName,
				saved.invisible
			)
			entity:SetPos(position)
			entity:SetAngles(angles)
		end
	end
end

function PLUGIN:SaveData()
	local npcs = {}

	for _, entity in ipairs(ents.FindByClass(NPC_CLASS)) do
		if (IsValid(entity)) then
			npcs[#npcs + 1] = {
				pos = entity:GetPos(),
				angles = entity:GetAngles(),
				model = entity:GetModel(),
				name = entity:GetDisplayName(),
				template = entity:GetTemplate(),
				sequence = entity:GetNPCSequence(),
				faction = entity:GetFaction(),
				environment = entity:GetEnvironment(),
				visibleName = entity:GetNetVar("npcBasicVisibleName", false),
				invisible = entity:GetNetVar("npcBasicInvisible", false)
			}
		end
	end

	self:SetData({
		templates = self.templates or {},
		npcs = npcs
	})
end

net.Receive("ixNPCBasicRequestEdit", function(_, client)
	local entity = net.ReadEntity()

	if (!client:IsAdmin() or !IsValid(entity) or entity:GetClass() != NPC_CLASS) then
		return
	end

	net.Start("ixNPCBasicOpenEdit")
		net.WriteEntity(entity)
	net.Send(client)
end)

net.Receive("ixNPCBasicApplyEdit", function(_, client)
	local entity = net.ReadEntity()
	local name = string.Trim(net.ReadString() or "")
	local model = string.Trim(net.ReadString() or "")
	local template = string.Trim(net.ReadString() or "")
	local faction = NPC_FACTIONS[string.lower(string.Trim(net.ReadString() or ""))]
	local environment = net.ReadBool()
	local visibleName = net.ReadBool()
	local invisible = net.ReadBool()
	local pitch = net.ReadFloat()
	local yaw = net.ReadFloat()
	local roll = net.ReadFloat()

	if (!client:IsAdmin() or !IsValid(entity) or entity:GetClass() != NPC_CLASS) then
		return
	end

	if (#name < 1 or #name > 80) then
		client:Notify("Имя должно быть от 1 до 80 символов.")
		return
	end

	if (#model > 255 or !util.IsValidModel(model)) then
		client:Notify("Путь к модели невалиден.")
		return
	end

	if (!faction) then
		client:Notify("Выберите корректное отношение.")
		return
	end

	if (pitch != pitch or math.abs(pitch) > 360000 or
		yaw != yaw or math.abs(yaw) > 360000 or
		roll != roll or math.abs(roll) > 360000) then
		client:Notify("Укажите корректные углы поворота.")
		return
	end

	local templateName = normalizeTemplateName(template)
	if (template != "" and (!templateName or !(PLUGIN.templates or {})[templateName])) then
		client:Notify("Данного разговора не существует.")
		return
	end

	entity:ApplyNPCBasicSettings(model, name, templateName or "", entity:GetNPCSequence(), faction, environment, visibleName, invisible)
	entity:SetAngles(Angle(
		(pitch + 180) % 360 - 180,
		(yaw + 180) % 360 - 180,
		(roll + 180) % 360 - 180
	))
	PLUGIN:SaveData()
	client:Notify("Статист обновлен.")
end)

net.Receive("ixNPCBasicSetSequence", function(_, client)
	local entity = net.ReadEntity()
	local sequence = string.Trim(net.ReadString() or "")

	if (!client:IsAdmin() or !IsValid(entity) or entity:GetClass() != NPC_CLASS) then
		return
	end

	if (#sequence < 1 or #sequence > 128 or !entity:SetNPCBasicSequence(sequence)) then
		client:Notify("Эта анимация недоступна на этом статисте.")
		return
	end

	PLUGIN:SaveData()
	client:Notify("Анимация статиста обновлена.")
end)

net.Receive("ixNPCBasicSaveTemplate", function(_, client)
	if (!client:IsAdmin()) then
		return
	end

	local name = normalizeTemplateName(net.ReadString())
	local lines = normalizeLines(net.ReadTable())

	if (!name or !lines) then
		client:Notify("Используйте валидный разговор с корректным количеством символов.")
		return
	end

	PLUGIN.templates = PLUGIN.templates or {}
	PLUGIN.templates[name] = lines
	PLUGIN:SaveData()
	sendUpdatedTemplates(client)
	client:Notify("Разговор статиста сохранён.")
end)

net.Receive("ixNPCBasicDeleteTemplate", function(_, client)
	if (!client:IsAdmin()) then
		return
	end

	local name = normalizeTemplateName(net.ReadString())
	if (!name or !(PLUGIN.templates or {})[name]) then
		client:Notify("Разговор статиста не найден.")
		return
	end

	PLUGIN.templates[name] = nil
	PLUGIN:SaveData()
	sendUpdatedTemplates(client)
	client:Notify("Разговор статиста удалён.")
end)
