local PLUGIN = PLUGIN

PLUGIN.name = "Status Effects"
PLUGIN.author = ""
PLUGIN.description = "Temporary player buffs with a HUD indicator."

local buffPercentages = {
	[1] = 15,
	[2] = 25,
	[3] = 50
}

local buffDefinitions = {
	jug = {
		label = "JUG",
		itemFlag = "addJug",
		alternateItemFlag = "hasJug",
		levelKey = "JugLevel",
		alternateLevelKey = "JugBuffLevel",
		damageTypes = bit.bor(DMG_BULLET, DMG_CLUB, DMG_SLASH, DMG_BLAST)
	},
	speed = {
		label = "SPD",
		itemFlag = "addSpeed",
		alternateItemFlag = "hasSpeed",
		levelKey = "SpeedLevel"
	},
	stamup = {
		label = "STM",
		itemFlag = "addStamup",
		alternateItemFlag = "hasStamup",
		levelKey = "StamupLevel",
		alternateLevelKey = "StamupBuffLevel"
	}
}

if (SERVER) then
	resource.AddFile("materials/ui/shield.png")
	resource.AddFile("materials/ui/stam.png")
	resource.AddFile("materials/ui/food.png")

	local playerMeta = FindMetaTable("Player")
	if (!playerMeta.ixStatusEffectOriginalSetRunSpeed) then
		playerMeta.ixStatusEffectOriginalSetRunSpeed = playerMeta.SetRunSpeed
	end

	local originalSetRunSpeed = playerMeta.ixStatusEffectOriginalSetRunSpeed
	playerMeta.SetRunSpeed = function(client, speed)
		local effect = client.ixStatusEffects and client.ixStatusEffects.speed

		if (effect and effect.expires > CurTime() and isnumber(speed)) then
			if (client.ixStatusAppliedRunSpeed and
				math.abs(speed - client.ixStatusAppliedRunSpeed) < 0.01) then
				return
			end

			client.ixStatusBaseRunSpeed = speed

			local percent = buffPercentages[effect.level]
			if (percent and speed > client:GetWalkSpeed()) then
				speed = speed * (1 + percent / 100)
				client.ixStatusAppliedRunSpeed = speed
			else
				client.ixStatusAppliedRunSpeed = nil
			end

			if (math.abs(client:GetRunSpeed() - speed) < 0.01) then
				return
			end
		else
			client.ixStatusBaseRunSpeed = nil
			client.ixStatusAppliedRunSpeed = nil
		end

		return originalSetRunSpeed(client, speed)
	end

	local function getTimerName(client, effect)
		local steamID = client:SteamID64()

		if (!isstring(steamID) or steamID == "") then
			steamID = tostring(client:UserID())
		end

		return "ixStatusEffect_" .. steamID .. "_" .. effect
	end

	local function syncEffects(client)
		local active = {}

		for effect, data in pairs(client.ixStatusEffects or {}) do
			if (data.expires > CurTime()) then
				active[effect] = {
					level = data.level,
					expires = data.expires
				}
			end
		end

		client:SetNetVar("statusEffects", next(active) and active or nil)
	end

	local function restoreRunSpeed(client)
		local baseSpeed = client.ixStatusBaseRunSpeed
		if (isnumber(baseSpeed)) then
			client:SetRunSpeed(baseSpeed)
		end
	end

	local function applyEffect(client, effect, level, duration)
		local now = CurTime()
		local effects = client.ixStatusEffects or {}
		local current = effects[effect]
		local newExpiry = now + duration

		if (current and current.expires <= now) then
			effects[effect] = nil
			current = nil
		end

		if (current) then
			if (current.level > level) then
				return false
			end

			current.level = level
			current.expires = newExpiry
		else
			current = {
				level = level,
				expires = newExpiry
			}
			effects[effect] = current
		end

		client.ixStatusEffects = effects
		if (effect == "speed") then
			client:SetRunSpeed(client.ixStatusBaseRunSpeed or client:GetRunSpeed())
		end

		local timerName = getTimerName(client, effect)
		timer.Remove(timerName)
		timer.Create(timerName, math.max(current.expires - now, 0.1), 1, function()
			if (!IsValid(client) or !client.ixStatusEffects) then
				return
			end

			local active = client.ixStatusEffects[effect]
			if (active and active.expires <= CurTime()) then
				client.ixStatusEffects[effect] = nil
				if (effect == "speed") then
					restoreRunSpeed(client)
				end
				syncEffects(client)
			end
		end)

		syncEffects(client)
		return true
	end

	function PLUGIN:ApplyItemBuffs(client, item)
		if (!IsValid(client) or !client:IsPlayer() or !item) then
			return false
		end

		local duration = math.max(tonumber(item.buffDuration) or 0, 0.1)
		local applied = false

		for effect, definition in pairs(buffDefinitions) do
			if (item[definition.itemFlag] == true or item[definition.alternateItemFlag] == true) then
				local level = tonumber(item[definition.levelKey])
				if (!level and definition.alternateLevelKey) then
					level = tonumber(item[definition.alternateLevelKey])
				end

				level = math.Clamp(math.floor(level or 1), 1, 3)
				applyEffect(client, effect, level, duration)
				applied = true
			end
		end

		return applied
	end

	function PLUGIN:ClearEffects(client)
		if (!IsValid(client) or !client:IsPlayer()) then
			return false
		end

		for effect in pairs(buffDefinitions) do
			timer.Remove(getTimerName(client, effect))
		end

		client.ixStatusEffects = nil
		restoreRunSpeed(client)
		client:SetNetVar("statusEffects", nil)
		return true
	end

	function PLUGIN:ApplyAllEffects(client, level, duration)
		if (!IsValid(client) or !client:IsPlayer() or !client:GetCharacter() or
			!isnumber(level) or level < 1 or level > 3 or level != math.floor(level) or
			!isnumber(duration) or duration <= 0 or duration != duration or duration == math.huge) then
			return false
		end

		self:ClearEffects(client)

		for effect in pairs(buffDefinitions) do
			applyEffect(client, effect, level, duration)
		end

		return true
	end

	function PLUGIN:PrePlayerLoadedCharacter(client, character, lastCharacter)
		if (lastCharacter) then
			self:ClearEffects(client)
		end
	end

	function PLUGIN:EntityTakeDamage(target, damageInfo)
		if (!IsValid(target) or !target:IsPlayer() or !damageInfo) then
			return
		end

		local effect = target.ixStatusEffects and target.ixStatusEffects.jug
		if (!effect or effect.expires <= CurTime()) then
			return
		end

		local damageType = damageInfo:GetDamageType()
		if (bit.band(damageType, buffDefinitions.jug.damageTypes) == 0) then
			return
		end

		damageInfo:ScaleDamage(1 - (buffPercentages[effect.level] / 100))
	end

	function PLUGIN:AdjustStaminaOffsetRunning(client, offset)
		local effect = client.ixStatusEffects and client.ixStatusEffects.stamup
		if (effect and effect.expires > CurTime() and offset < 0) then
			return offset * (1 - (buffPercentages[effect.level] / 100))
		end
	end

	function PLUGIN:PlayerDisconnected(client)
		for effect in pairs(buffDefinitions) do
			timer.Remove(getTimerName(client, effect))
		end

		if (IsValid(client) and client:IsPlayer()) then
			self:ClearEffects(client)
		end

		client.ixStatusBaseRunSpeed = nil
		client.ixStatusAppliedRunSpeed = nil
	end
end

ix.command.Add("CharClearEffect", {
	description = "Убрать все эффекты игроку.",
	adminOnly = true,
	arguments = {
		ix.type.player
	},
	OnRun = function(self, client, target)
		local plugin = ix.plugin.Get("status_effects")
		if (!plugin or !plugin:ClearEffects(target)) then
			return "Не получилось убрать эффекты."
		end

		return "Убраны все эффекты с " .. target:Name() .. "."
	end
})

ix.command.Add("CharGiveEffect", {
	description = "Дает все эффекты выбранного уровня определенному персонажу.",
	adminOnly = true,
	arguments = {
		ix.type.number,
		ix.type.number,
		ix.type.player
	},
	argumentNames = {
		"level (1-3)",
		"duration (seconds)",
		"target"
	},
	OnRun = function(self, client, level, duration, target)
		if (level < 1 or level > 3 or level != math.floor(level)) then
			return "Уровень должен быть от 1 до 3."
		end

		if (duration <= 0 or duration != duration or duration == math.huge) then
			return "Выставите валидное значение времени."
		end

		local plugin = ix.plugin.Get("status_effects")
		if (!plugin or !plugin:ApplyAllEffects(target, level, duration)) then
			return "Не получилось выдать эффекты этому игроку."
		end

		if (level == 3) then
			return target:Name() .. " теперь сильнее, быстрее, лучше!"
		end

		return "Выданы эффекты " .. target:Name() .. " на " ..
			level .. " уровень на " .. duration .. " секунд."
	end
})

if (CLIENT) then
	local buffLevelColors = {
		[1] = color_white,
		[2] = Color(255, 215, 0),
		[3] = Color(170, 85, 255)
	}

	local hudEffects = {
		{
			id = "jug",
			label = "JUG",
			icon = Material("ui/shield.png")
		},
		{
			id = "speed",
			label = "SPD",
			icon = Material("ui/stam.png")
		},
		{
			id = "stamup",
			label = "STM",
			icon = Material("ui/food.png")
		}
	}

	PLUGIN.hudEffects = hudEffects
	PLUGIN.buffLevelColors = buffLevelColors

	function PLUGIN:HUDPaint()
		local client = LocalPlayer()
		if (!IsValid(client) or !client:GetCharacter() or
			(ix and ix.option and ix.option.Get and ix.option.Get("thirdpersonEnabled", false))) then
			return
		end

		local effects = client:GetNetVar("statusEffects", {})
		local scale = ScrH() / 1080
		local x = 30 * scale
		local y = ScrH() - 230 * scale
		local now = CurTime()

		for _, definition in ipairs(hudEffects) do
			local effect = effects[definition.id]

			if (effect and effect.expires > now) then
				local color = buffLevelColors[effect.level] or color_white
				local alpha = 255
				local remaining = effect.expires - now

				if (remaining <= 3) then
					alpha = math.floor(now * 12) % 2 == 0 and 255 or 0
				elseif (remaining <= 10) then
					alpha = 80 + (math.sin(now * math.pi * 4) + 1) * 87.5
				end

				surface.SetDrawColor(color.r, color.g, color.b, alpha)
				surface.SetMaterial(definition.icon)
				surface.DrawTexturedRect(x, y, 16 * scale, 16 * scale)

				x = x + 24 * scale
			end
		end
	end
end
