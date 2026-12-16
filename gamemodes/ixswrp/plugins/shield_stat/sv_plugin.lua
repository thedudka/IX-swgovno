local PLUGIN = PLUGIN

local SHIELD_MAX = 100
local REGEN_DELAY = 8
local REGEN_DURATION = 8
local ARMOR_RATIO = 0.2
local ARMOR_BONUS = 0.5
local DAMAGE_RESISTANCE = 0.25
local SHIELD_DAMAGE_TYPES = bit.bor(DMG_BULLET, DMG_CLUB, DMG_BLAST, DMG_SLASH)
local SHIELD_SOUND_LEVEL = 60
local SHIELD_SOUND_VOLUME = 0.5
local REGEN_SOUND = "ui/shield/shield_charge.wav"
local SHIELD_HIT_SOUND = "ui/shield/shield_hit.wav"
local SHIELD_DEPLETED_SOUND_1 = "ui/shield/shield_out1.wav"
local SHIELD_DEPLETED_SOUND_2 = "ui/shield/shield_out2.wav"
local SHIELD_FULL_SOUND = "ui/shield/shield_full.wav"

util.AddNetworkString("ixShieldStatSpark")
util.AddNetworkString("ixShieldStatHUDHit")

local function getTimerName(client, suffix)
	return "ixShieldStat_" .. client:EntIndex() .. "_" .. suffix
end

local function playShieldSound(client, soundPath, pitch)
	if (soundPath == "PUT ME HERE" or soundPath == "") then
		return
	end

	client:EmitSound(soundPath, SHIELD_SOUND_LEVEL, pitch or 100, SHIELD_SOUND_VOLUME)
end

local function playShieldDepletedSound(client)
	local soundPath = math.random(2) == 1 and SHIELD_DEPLETED_SOUND_1 or SHIELD_DEPLETED_SOUND_2
	playShieldSound(client, soundPath)
end

local function stopRegenSound(client)
	client:StopSound(REGEN_SOUND)

	if (client.ixShieldRegenSound) then
		client.ixShieldRegenSound:Stop()
		client.ixShieldRegenSound = nil
	end
end

local function startRegenSound(client)
	stopRegenSound(client)

	client.ixShieldRegenSound = CreateSound(client, REGEN_SOUND)
	client.ixShieldRegenSound:SetSoundLevel(SHIELD_SOUND_LEVEL)
	client.ixShieldRegenSound:PlayEx(SHIELD_SOUND_VOLUME, 100)
end

local function restoreShieldBloodColor(client)
	if (client.ixShieldOriginalBloodColor ~= nil) then
		client:SetBloodColor(client.ixShieldOriginalBloodColor)
		client.ixShieldOriginalBloodColor = nil
	end
end

local function syncShieldBloodColor(client)
	if (not client:HaveShield()) then
		restoreShieldBloodColor(client)
		return
	end

	if (client.ixShieldOriginalBloodColor == nil) then
		client.ixShieldOriginalBloodColor = client:GetBloodColor()
	end

	local shield = client:Armor() - (client.ixShieldFraction or 0)
	client:SetBloodColor(shield > 0 and DONT_BLEED or client.ixShieldOriginalBloodColor)
end

local function getShieldDamage(damageInfo)
	local damage = damageInfo:GetDamage()

	if (bit.band(damageInfo:GetDamageType(), SHIELD_DAMAGE_TYPES) ~= 0) then
		damage = damage * (1 - DAMAGE_RESISTANCE)
	end

	return damage
end

local function stopRegeneration(client)
	timer.Remove(getTimerName(client, "delay"))
	timer.Remove(getTimerName(client, "regen"))
	stopRegenSound(client)

	client.ixShieldRegenerating = nil
end

local function createShieldSparks(client, damageInfo)
	local damagePos = damageInfo:GetDamagePosition()

	if (damagePos == Vector(0, 0, 0)) then
		damagePos = client:WorldSpaceCenter()
	end

	net.Start("ixShieldStatSpark")
		net.WriteVector(damagePos)
		net.WriteVector(damageInfo:GetDamageForce():GetNormalized())
	net.SendPVS(damagePos)
end

local function applyShieldHitFeedback(client, damage, damageInfo)
	playShieldSound(client, SHIELD_HIT_SOUND, math.random(90, 110))
	createShieldSparks(client, damageInfo)

	local punch = math.Clamp(damage * 0.1, 1, 6)
	client:ViewPunch(Angle(-punch, math.Rand(-punch * 0.25, punch * 0.25), 0))

	net.Start("ixShieldStatHUDHit")
	net.Send(client)
end

local function beginRegeneration(client)
	if (not IsValid(client)) then
		return
	end

	if (not client:Alive() or not client:HaveShield()) then
		stopRegeneration(client)
		return
	end

	local currentArmor = math.Clamp(client:Armor() - (client.ixShieldFraction or 0), 0, SHIELD_MAX)
	if (currentArmor >= SHIELD_MAX) then
		stopRegeneration(client)
		return
	end

	client.ixShieldFraction = 0
	startRegenSound(client)
	client.ixShieldRegenerating = true

	local startArmor = currentArmor
	local regenDuration = REGEN_DURATION * (SHIELD_MAX - startArmor) / SHIELD_MAX
	local regenInterval = regenDuration / math.ceil(SHIELD_MAX - startArmor)
	local startTime = CurTime()
	local regenTimerName = getTimerName(client, "regen")

	timer.Create(regenTimerName, regenInterval, 0, function()
		if (not IsValid(client)) then
			timer.Remove(regenTimerName)
			return
		end

		if (not client:Alive() or not client:HaveShield()) then
			stopRegeneration(client)
			return
		end

		local progress = math.Clamp((CurTime() - startTime) / regenDuration, 0, 1)
		client:SetArmor(math.floor(startArmor + (SHIELD_MAX - startArmor) * progress))
		client.ixShieldFraction = 0
		syncShieldBloodColor(client)

		if (progress >= 1) then
			client:SetArmor(SHIELD_MAX)
			client.ixShieldFraction = 0
			stopRegeneration(client)
			playShieldSound(client, SHIELD_FULL_SOUND)
		end
	end)
end

local function startRegenerationDelay(client)
	timer.Remove(getTimerName(client, "delay"))
	timer.Remove(getTimerName(client, "regen"))
	stopRegenSound(client)
	client.ixShieldRegenerating = nil

	timer.Create(getTimerName(client, "delay"), REGEN_DELAY, 1, function()
		beginRegeneration(client)
	end)
end

hook.Add("PlayerTraceAttack", "ixShieldStatTraceAttack", function(client, damageInfo)
	if (not IsValid(client) or not client:IsPlayer() or not client:HaveShield()
	or not client:Alive() or client:Armor() <= 0 or damageInfo:GetDamage() <= 0
	or bit.band(damageInfo:GetDamageType(), SHIELD_DAMAGE_TYPES) == 0) then
		return
	end

	local shield = math.max(client:Armor() - (client.ixShieldFraction or 0), 0)
	local damage = getShieldDamage(damageInfo)
	local armorCost = damage * (1 - ARMOR_RATIO) * ARMOR_BONUS

	if (armorCost >= shield) then
		restoreShieldBloodColor(client)
	end
end)

function PLUGIN:PostPlayerLoadout(client)
	if (not client:HaveShield()) then
		stopRegeneration(client)
		client.ixShieldFraction = 0
		syncShieldBloodColor(client)
		return
	end

	client:SetMaxArmor(SHIELD_MAX)
	client:SetArmor(SHIELD_MAX)
	client.ixShieldFraction = 0
	syncShieldBloodColor(client)
end

hook.Add("EntityTakeDamage", "ixShieldStatDamage", function(client, damageInfo)
	if (not IsValid(client) or not client:IsPlayer() or not client:HaveShield()
	or not client:Alive() or damageInfo:GetDamage() <= 0
	or bit.band(damageInfo:GetDamageType(), SHIELD_DAMAGE_TYPES) == 0) then
		return
	end

	damageInfo:ScaleDamage(1 - DAMAGE_RESISTANCE)

	startRegenerationDelay(client)

	local shield = math.Clamp(client:Armor() - (client.ixShieldFraction or 0), 0, SHIELD_MAX)
	if (shield <= 0) then
		syncShieldBloodColor(client)
		return
	end

	local damage = damageInfo:GetDamage()
	local armorCost = damage * (1 - ARMOR_RATIO) * ARMOR_BONUS
	local absorbedCost = math.min(armorCost, shield)

	if (absorbedCost > 0) then
		applyShieldHitFeedback(client, damage, damageInfo)
	end

	if (armorCost < shield) then
		local remainingShield = shield - armorCost
		local displayedShield = math.ceil(remainingShield)

		client:SetArmor(displayedShield)
		client.ixShieldFraction = displayedShield - remainingShield
		syncShieldBloodColor(client)
		damageInfo:SetDamage(0)
	elseif (armorCost >= shield) then
		local healthDamage = math.max(damage - shield / ARMOR_BONUS, 0)

		client:SetArmor(0)
		client.ixShieldFraction = 0
		syncShieldBloodColor(client)
		damageInfo:SetDamage(healthDamage)
		playShieldDepletedSound(client)
	end
end)

hook.Add("PlayerDeath", "ixShieldStatDeath", function(client)
	if (IsValid(client)) then
		stopRegeneration(client)
		restoreShieldBloodColor(client)
	end
end)

hook.Add("PlayerDisconnected", "ixShieldStatDisconnect", function(client)
	if (IsValid(client)) then
		stopRegeneration(client)
	end
end)
