AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "Landmine Trigger"
ENT.Spawnable = false
ENT.bNoPersist = true

function ENT:Initialize()
	if (CLIENT) then
		return
	end

	self:SetModel("models/hunter/blocks/cube025x025x025.mdl")
	self:SetNoDraw(true)
	self:SetMoveType(MOVETYPE_NONE)
	self:SetSolid(SOLID_NONE)
	self:SetTakeDamage(DAMAGE_NO)
	self:NextThink(CurTime())
end

function ENT:Think()
	if (CLIENT) then
		return
	end

	local mine = self:GetParent()

	if (!IsValid(mine)) then
		self:NextThink(CurTime() + 0.1)
		return true
	end

	local triggerMins, triggerMaxs = self:WorldSpaceAABB()
	local center = (triggerMins + triggerMaxs) * 0.5
	local triggerRadius = ((triggerMaxs - triggerMins) * 0.5):Length()

	for _, ent in ipairs(ents.FindInSphere(center, triggerRadius + 128)) do
		if (IsValid(ent) and ent != self and ent != mine) then
			local isSolidPlayer = ent:IsPlayer()
				and ent:GetMoveType() != MOVETYPE_NOCLIP
				and ent:GetSolid() != SOLID_NONE
			local isTarget = isSolidPlayer or ent:IsNPC() or ent:IsNextBot()
				or ent:GetClass() == "prop_ragdoll"

			if (isTarget) then
				local entityMins, entityMaxs = ent:WorldSpaceAABB()
				local overlaps = entityMaxs.x >= triggerMins.x and entityMins.x <= triggerMaxs.x
					and entityMaxs.y >= triggerMins.y and entityMins.y <= triggerMaxs.y
					and entityMaxs.z >= triggerMins.z and entityMins.z <= triggerMaxs.z

				if (overlaps) then
					mine:Explode()
					break
				end
			end
		end
	end

	self:NextThink(CurTime() + 0.1)
	return true
end
