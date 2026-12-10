AddCSLuaFile()

ENT.Type = "ai"
ENT.Base = "base_anim"
ENT.PrintName = "Статист"
ENT.Category = "Helix NPC"
ENT.Spawnable = true
ENT.AdminOnly = true

local factionNames = {
	hostile = "Hostile",
	neutral = "Neutral",
	friendly = "Friendly"
}

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "Environment")
	self:NetworkVar("String", 0, "DisplayName")
	self:NetworkVar("String", 1, "Template")
	self:NetworkVar("String", 2, "NPCSequence")
	self:NetworkVar("String", 3, "Faction")
end

function ENT:ApplyNPCBasicVisibility()
	if (self:GetNetVar("npcBasicInvisible", false)) then
		self:SetMaterial("invi")
		self:SetRenderMode(RENDERMODE_TRANSALPHA)
	else
		self:SetMaterial("")
		self:SetRenderMode(RENDERMODE_NORMAL)
	end
end

function ENT:ApplyNPCBasicSettings(model, displayName, template, sequence, faction, environment, visibleName, invisible)
	if (isstring(model) and model != "") then
		self:SetModel(model)
		self:SetHullType(HULL_HUMAN)
		self:SetHullSizeNormal()
		self:SetSolid(SOLID_BBOX)
	end

	self:SetDisplayName(displayName or "NPC")
	self:SetTemplate(template or "")
	self:SetFaction(factionNames[string.lower(tostring(faction or "neutral"))] or "Neutral")
	self:SetEnvironment(environment == true)
	self:SetNetVar("npcBasicVisibleName", visibleName == true)
	self:SetNetVar("npcBasicInvisible", invisible == true)
	self:ApplyNPCBasicVisibility()

	local sequenceID = self:LookupSequence(sequence or "")
	if (sequenceID and sequenceID >= 0) then
		self:SetNPCSequence(sequence or "")
		self:ResetSequence(sequenceID)
		self:SetCycle(0)
		self:SetPlaybackRate(1)
	else
		self:SetNPCSequence("")
	end
end

function ENT:SetNPCBasicSequence(sequence)
	local sequenceID = self:LookupSequence(sequence)
	if (!sequenceID or sequenceID < 0) then
		return false
	end

	self:SetNPCSequence(sequence)
	self:ResetSequence(sequenceID)
	self:SetCycle(0)
	self:SetPlaybackRate(1)
	return true
end
