AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local COOLDOWN = 5

function ENT:Initialize()
	self:SetModel("models/barney.mdl")
	self:SetHullType(HULL_HUMAN)
	self:SetHullSizeNormal()
	self:SetNPCState(NPC_STATE_SCRIPT)
	self:SetSolid(SOLID_BBOX)
	self:SetUseType(SIMPLE_USE)
	self:CapabilitiesAdd(CAP_ANIMATEDFACE)
	self.VJ_NPC_Class = {
		"CLASS_ALIENSWARM",
		"CLASS_CIS",
		"CLASS_DARK_MESSIAH",
		"CLASS_GALACTIC_REPUBLIC",
		"CLASS_PLAYER_ALLY",
		"CLASS_REPUBLIC"
	}
	self.AlliedWithPlayerAllies = true

	self:SetDisplayName("NPC")
	self:SetTemplate("")
	self:SetNPCSequence("")
	self:SetFaction("Neutral")
	self:SetEnvironment(false)
	self:SetNetVar("npcBasicVisibleName", false)
	self:SetNetVar("npcBasicInvisible", false)
	self.ixUseCooldowns = {}
	self.ixPreviousLines = {}
end

function ENT:Use(activator)
	if (!IsValid(activator) or !activator:IsPlayer() or !activator:Alive()) then
		return
	end

	self.ixUseCooldowns = self.ixUseCooldowns or {}
	self.ixPreviousLines = self.ixPreviousLines or {}

	local steamID = activator:SteamID64()
	if (!isstring(steamID) or steamID == "") then
		steamID = tostring(activator:UserID())
	end

	local now = CurTime()
	if ((self.ixUseCooldowns[steamID] or 0) > now) then
		return
	end

	local plugin = ix.plugin.Get("npc_basic")
	local template = plugin and plugin.templates and plugin.templates[self:GetTemplate()]
	if (!istable(template) or #template == 0) then
		return
	end

	local validLines = {}
	for _, line in ipairs(template) do
		if (isstring(line) and line != "") then
			validLines[#validLines + 1] = line
		end
	end

	if (#validLines == 0) then
		return
	end

	local previous = self.ixPreviousLines[steamID]
	local index = math.random(#validLines)

	if (#validLines > 1 and previous == index) then
		index = math.random(#validLines - 1)
		if (index >= previous) then
			index = index + 1
		end
	end

	local line = validLines[index]

	local displayName = self:GetDisplayName()
	if (!isstring(displayName) or displayName == "") then
		displayName = "NPC"
	end

	self.ixUseCooldowns[steamID] = now + COOLDOWN
	self.ixPreviousLines[steamID] = index

	net.Start("ixNPCBasicSpeech")
		net.WriteString(displayName)
		net.WriteString(line)
		net.WriteBool(self:GetEnvironment())
	net.Send(activator)
end

function ENT:SpawnFunction(client, trace, className)
	if (!trace.Hit or !client:IsAdmin()) then
		return
	end

	local entity = ents.Create(className or "ix_npc_basic")
	if (!IsValid(entity)) then
		return
	end

	entity:SetPos(trace.HitPos + trace.HitNormal * 16)
	entity:Spawn()
	entity:Activate()
	entity:DropToFloor()

	return entity
end
