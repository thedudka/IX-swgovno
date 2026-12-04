AddCSLuaFile()

SWEP.Base = "weapon_base"
SWEP.PrintName = "Anti-Personnel Mine"
SWEP.Category = "Helix"
SWEP.Spawnable = false
SWEP.AdminOnly = true
SWEP.IsAlwaysRaised = true
SWEP.DrawViewModel = false
SWEP.UseHands = false
SWEP.ViewModel = ""
SWEP.WorldModel = "models/props/starwars/weapons/ap_mine.mdl"
SWEP.HoldType = "normal"
SWEP.Instructions = "ЛКМ: Установить мину"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
	self:SetHoldType("normal")
	self:SetNoDraw(true)
end

function SWEP:Deploy()
	self:SetHoldType("normal")
	self:SetNoDraw(true)
	return true
end

local function findWeaponItem(weapon, client)
	local item = weapon.ixItem

	if (item and item.class == weapon:GetClass()) then
		return item
	end

	local character = client:GetCharacter()
	local inventory = character and character:GetInventory()

	if (inventory) then
		for _, inventoryItem in pairs(inventory:GetItems()) do
			if (inventoryItem.class == weapon:GetClass() and inventoryItem:GetData("equip")) then
				return inventoryItem
			end
		end
	end
end

local function consumeWeaponItem(weapon, client, item)
	weapon.ixItem = nil
	client:StripWeapon(weapon:GetClass())

	if (item.weaponCategory) then
		client.carryWeapons = client.carryWeapons or {}

		if (client.carryWeapons[item.weaponCategory] == weapon) then
			client.carryWeapons[item.weaponCategory] = nil
		end
	end

	item:Remove()
end

local function getSurfacePlacement(client, weapon)
	local traceStart = client:GetShootPos()
	local trace = util.TraceLine({
		start = traceStart,
		endpos = traceStart + client:GetAimVector() * 96,
		filter = {client, weapon},
		mask = MASK_SOLID
	})

	if (!trace.Hit or trace.HitSky or !trace.HitWorld
		or !isvector(trace.HitNormal) or trace.HitNormal:LengthSqr() < 0.001) then
		return
	end

	local surfaceNormal = trace.HitNormal:GetNormalized()
	local worldUp = Vector(0, 0, 1)
	local longAxis = worldUp - surfaceNormal * worldUp:Dot(surfaceNormal)

	if (longAxis:LengthSqr() < 0.001) then
		local aimRight = client:EyeAngles():Right()
		longAxis = aimRight - surfaceNormal * aimRight:Dot(surfaceNormal)
	end

	longAxis:Normalize()
	return {
		surfacePosition = trace.HitPos,
		surfaceNormal = surfaceNormal,
		angles = longAxis:AngleEx(surfaceNormal)
	}
end

local function getModelSurfacePosition(model, placement)
	local mins, maxs = model:OBBMins(), model:OBBMaxs()
	local minDistance = math.huge

	for _, x in ipairs({mins.x, maxs.x}) do
		for _, y in ipairs({mins.y, maxs.y}) do
			for _, z in ipairs({mins.z, maxs.z}) do
				local corner = Vector(x, y, z)
				corner:Rotate(placement.angles)
				minDistance = math.min(minDistance, corner:Dot(placement.surfaceNormal))
			end
		end
	end

	return placement.surfacePosition - placement.surfaceNormal * minDistance
end

function SWEP:PrimaryAttack()
	self:SetNextPrimaryFire(CurTime() + 1)

	if (CLIENT) then
		return
	end

	local client = self:GetOwner()

	if (!IsValid(client)) then
		return
	end

	local placement = getSurfacePlacement(client, self)

	if (!placement) then
		client:Notify("Мину можно установить только на землю.")
		return
	end

	local item = findWeaponItem(self, client)

	if (!item) then
		client:Notify("Установка мины не удалась.")
		return
	end

	local mine = ents.Create("ix_landmine_plant")

	if (!IsValid(mine)) then
		client:Notify("Установка мины не удалась.")
		return
	end

	mine:SetPos(placement.surfacePosition + placement.surfaceNormal * 16)
	mine:SetAngles(placement.angles)
	mine:SetOwner(client)
	mine:Spawn()

	if (!IsValid(mine)) then
		client:Notify("Установка мины не удалась.")
		return
	end

	mine:SetPos(getModelSurfacePosition(mine, placement))
	mine:Activate()

	local physObj = mine:GetPhysicsObject()

	if (IsValid(physObj)) then
		physObj:EnableMotion(false)
		physObj:Sleep()
	else
		mine:SetMoveType(MOVETYPE_NONE)
		mine:SetSolid(SOLID_BBOX)
	end

	client:EmitSound("timebomb/plant.wav")
	client:Notify("Вы установили мину.")
	consumeWeaponItem(self, client, item)
end

function SWEP:SecondaryAttack()
end

if (CLIENT) then
	function SWEP:DrawWorldModel()
	end

	hook.Add("PostDrawOpaqueRenderables", "ixAPMinePlacementPreview", function()
		local client = LocalPlayer()

		if (!IsValid(client) or !client:Alive() or client:InVehicle()) then
			return
		end

		local weapon = client:GetActiveWeapon()

		if (!IsValid(weapon) or weapon:GetClass() != "ix_ap_mine") then
			return
		end

		local model = weapon.ixPlacementPreview

		if (!IsValid(model)) then
			model = ClientsideModel(weapon.WorldModel, RENDERGROUP_OPAQUE)

			if (!IsValid(model)) then
				return
			end

			model:SetNoDraw(true)
			model:SetMaterial("models/debug/debugwhite")
			model:SetRenderMode(RENDERMODE_TRANSALPHA)
			weapon.ixPlacementPreview = model
		end

		local placement = getSurfacePlacement(client, weapon)

		if (!placement) then
			return
		end

		model:SetAngles(placement.angles)
		model:SetPos(getModelSurfacePosition(model, placement))

		render.SetColorModulation(0, 180 / 255, 25 / 255)
		render.SetBlend(0.5)
		model:DrawModel()
		render.SetBlend(1)
		render.SetColorModulation(1, 1, 1)
	end)

	function SWEP:OnRemove()
		if (IsValid(self.ixPlacementPreview)) then
			self.ixPlacementPreview:Remove()
		end
	end
end
