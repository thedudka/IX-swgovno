include("shared.lua")

ENT.PopulateEntityInfo = true

function ENT:OnPopulateEntityInfo(tooltip)
	hook.Run("PopulateEntityInfo", self, tooltip)
end

function ENT:Draw()
	self:DrawModel()
end
