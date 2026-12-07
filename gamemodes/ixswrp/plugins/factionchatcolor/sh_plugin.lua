local PLUGIN = PLUGIN

PLUGIN.name = "Faction сhat сolors"
PLUGIN.author = ""
PLUGIN.description = "Меняет цвета персонажей в чате в зависимости от фракции"

if CLIENT then
	ix.option.Add("factionChatColorOtherNames", ix.type.bool, true, {
		category = "chat"
	})

	ix.option.Add("factionChatColorOwnName", ix.type.bool, true, {
		category = "chat"
	})

	local function getFactionNameColor(speaker, name, anonymous)
		if anonymous or not IsValid(speaker) or not speaker:IsPlayer() then
			return
		end

		if speaker == LocalPlayer() then
			if not ix.option.Get("factionChatColorOwnName", true) then
				return
			end
		elseif not ix.option.Get("factionChatColorOtherNames", true) then
			return
		end

		local character = speaker:GetCharacter()
		if not character or name ~= character:GetName() then
			return
		end

		local characterClass = ix.class.Get(character:GetClass())
		if characterClass and characterClass.color then
			return characterClass.color
		end

		local faction = ix.faction.Get(character:GetFaction())
		return faction and faction.color
	end

	local function addFactionColoredName(self, chatType, speaker, text, anonymous, info)
		local name = anonymous and
			L"someone" or hook.Run("GetCharacterName", speaker, chatType) or
			(IsValid(speaker) and speaker:Name() or "Console")

		local color = self.color
		if self.GetColor then
			color = self:GetColor(speaker, text, info)
		end

		local nameColor = getFactionNameColor(speaker, name, anonymous)
		if not nameColor then
			local translated = L2(chatType .. "Format", name, text)
			chat.AddText(color, translated or string.format(self.format or "%s: \"%s\"", name, text))
			return
		end

		local marker = "\1ixFactionName" .. tostring({}) .. "\2"
		local formatted = L2(chatType .. "Format", marker, text) or
			string.format(self.format or "%s: \"%s\"", marker, text)
		local start, finish = string.find(formatted, marker, 1, true)

		if not start then
			chat.AddText(color, formatted)
			return
		end

		chat.AddText(
			color,
			string.sub(formatted, 1, start - 1),
			nameColor,
			name,
			color,
			string.sub(formatted, finish + 1)
		)
	end

	local function applyChatClassOverrides()
		for _, chatType in ipairs({"ic", "w", "y", "r", "radio"}) do
			local uniqueID = chatType
			local class = ix.chat.classes[chatType]
			if class and not class.ixFactionNameColor then
				class.ixFactionNameColor = true
				class.OnChatAdd = function(self, speaker, text, anonymous, info)
					addFactionColoredName(self, uniqueID, speaker, text, anonymous, info)
				end
			end
		end
	end

	hook.Add("InitializedChatClasses", "ixFactionChatNameColors", applyChatClassOverrides)

	if ix.chat.classes.ic and ix.chat.classes.w and ix.chat.classes.y then
		applyChatClassOverrides()
	end
end
