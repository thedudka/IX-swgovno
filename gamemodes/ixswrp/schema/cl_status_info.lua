surface.CreateFont( "ixStatusFont", {
	font = "Doubleplus",
	size = 22,
	weight = 600,
	extended = true
} )

local buffDescriptions = {
	{
		itemFlag = "hasJug",
		alternateItemFlag = "addJug",
		levelKey = "JugLevel",
		alternateLevelKey = "JugBuffLevel",
		label = "УКРЕПЛЯЕТ"
	},
	{
		itemFlag = "hasSpeed",
		alternateItemFlag = "addSpeed",
		levelKey = "SpeedLevel",
		label = "БОДРИТ"
	},
	{
		itemFlag = "hasStamup",
		alternateItemFlag = "addStamup",
		levelKey = "StamupLevel",
		alternateLevelKey = "StamupBuffLevel",
		label = "НАСЫЩАЕТ"
	}
}

local buffLevels = {
	[1] = "НЕМНОГО",
	[2] = "УМЕРЕННО",
	[3] = "СИЛЬНО"
}

local durationDescriptions = {
	[130] = "очень мало времени",
	[210] = "непродолжительное время",
	[300] = "средне по времени",
	[440] = "продолжительное время",
}

local function getBuffText(item)
	local descriptions = {}

	for _, definition in ipairs(buffDescriptions) do
		if (item[definition.itemFlag] == true or item[definition.alternateItemFlag] == true) then
			local level = tonumber(item[definition.levelKey])

			if (!level and definition.alternateLevelKey) then
				level = tonumber(item[definition.alternateLevelKey])
			end

			level = math.Clamp(math.floor(level or 1), 1, 3)
			descriptions[#descriptions + 1] = buffLevels[level] .. " " .. definition.label
		end
	end

	return #descriptions > 0 and table.concat(descriptions, ", ") or nil
end

local function getDurationText(item)
	local duration = tonumber(item.buffDuration) or 0

	for _, threshold in ipairs({130, 210, 300, 440}) do
		if (duration <= threshold) then
			return durationDescriptions[threshold]
		end
	end

	return "крайне долго"
end

local function addStatusInfo(tooltip, item)
	if (!item) then
		return
	end

	local buffText = getBuffText(item)
	if (!buffText) then
		return
	end

	local row = tooltip:AddRow("statusEffectInfo")
	if (!IsValid(row)) then
		return
	end

	local lastZ = -1
	for _, existingRow in ipairs(tooltip:GetChildren()) do
		if (existingRow != row and IsValid(existingRow)) then
			lastZ = math.max(lastZ, existingRow:GetZPos())
		end
	end

	row:SetZPos(lastZ + 10)
	row:SetText(buffText .. "\nЭффект длится " .. getDurationText(item))
	row:SetFont("ixStatusFont")
	row:SetBackgroundColor(Color(206, 209, 7, 131))
	row:SetTextColor(color_white)
	row:SizeToContents()
end

hook.Add("PopulateEntityInfo", "ixStatusEffectEntityInfo", function(entity, tooltip)
	if (!IsValid(entity) or !entity.GetItemTable) then
		return
	end

	addStatusInfo(tooltip, entity:GetItemTable())
end)

hook.Add("PopulateItemTooltip", "ixStatusEffectItemTooltip", function(tooltip, item)
	addStatusInfo(tooltip, item)
end)
