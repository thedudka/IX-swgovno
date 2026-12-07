AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Landmine"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.bNoPersist = true

local DEFUSE_TIME = 3
local DEFUSE_KIT_ITEM_ID = "defusekit"
local DEFUSE_ITEM_ID = "ap_mineshell"
local DEFUSE_MINE_ITEM_ID = "item_ap_mine"

function ENT:Initialize()
	if (CLIENT) then
		return
	end

	self:SetModel("models/props/starwars/weapons/ap_mine.mdl")
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetUseType(SIMPLE_USE)

	local physObj = self:GetPhysicsObject()

	if (!IsValid(physObj)) then
		self:PhysicsInitBox(self:OBBMins(), self:OBBMaxs())
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		physObj = self:GetPhysicsObject()
	end

	if (IsValid(physObj)) then
		physObj:Wake()
	else
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_BBOX)
	end

	local trigger = ents.Create("ix_landmine_trigger")

	if (!IsValid(trigger)) then
		ErrorNoHalt("[ap_mine] Failed to create ix_landmine_trigger.\n")
		return
	end

	trigger:SetPos(self:GetPos())
	trigger:SetAngles(self:GetAngles())
	trigger:Spawn()

	if (!IsValid(trigger)) then
		ErrorNoHalt("[ap_mine] Failed to spawn ix_landmine_trigger.\n")
		return
	end

	trigger:SetParent(self)
	trigger:SetLocalPos(vector_origin)
	trigger:SetLocalAngles(angle_zero)
	trigger:SetCollisionBounds(self:OBBMins(), self:OBBMaxs())
	trigger:Activate()
	self:DeleteOnRemove(trigger)
end

function ENT:OnTakeDamage(damageInfo)
	if (damageInfo:IsBulletDamage()) then
		self:Explode()
	end
end

function ENT:Use(activator, caller)
	if (!IsValid(caller) or !caller:IsPlayer() or !caller:GetCharacter()
		or IsValid(self.ixDefusingClient)) then
		return
	end

	local character = caller:GetCharacter()
	local inventory = character:GetInventory()
	local shellItem = ix.item.list[DEFUSE_ITEM_ID]

	if (!inventory) then
		caller:Notify("Инвентарь недоступен.")
		return
	end

	if (!inventory:HasItem(DEFUSE_KIT_ITEM_ID)) then
		caller:Notify("У вас нет набора для разминирования!")
		return
	end

	if (!shellItem) then
		caller:Notify("Предмет оболочки мины не зарегистрирован.")
		ErrorNoHalt("[ap_mine] Defuse item is not registered: "
			.. DEFUSE_ITEM_ID .. "\n")
		return
	end

	local mineItem = ix.item.list[DEFUSE_MINE_ITEM_ID]

	if (!mineItem) then
		caller:Notify("Предмета мины не существует.")
		ErrorNoHalt("[ap_mine] Defuse item is not registered: "
			.. DEFUSE_MINE_ITEM_ID .. "\n")
		return
	end

	self.ixDefusingClient = caller
	caller:EmitSound("ui/buttonclick.wav")
	caller:SetAction("Разминирование...", DEFUSE_TIME)

	local function resetDefuse()
		if (IsValid(self) and self.ixDefusingClient == caller) then
			self.ixDefusingClient = nil
		end

		if (IsValid(caller)) then
			caller:SetAction(false)
		end
	end

	caller:DoStaredAction(self, function()
		if (!IsValid(self) or !IsValid(caller) or caller:GetCharacter() != character
			or self.ixDefusingClient != caller) then
			resetDefuse()
			return
		end

		local rewardItem = math.random(1, 5) == 1 and mineItem or shellItem
		local x, addError = inventory:Add(rewardItem.uniqueID)

		if (!x) then
			resetDefuse()

			if (addError == "noFit") then
				caller:Notify("Инвентарь полон!")
			else
				caller:Notify("Не удалось получить предмет за разминирование.")
				ErrorNoHalt("[ap_mine] Failed to add defused landmine item: "
					.. tostring(addError) .. "\n")
			end

			return
		end

		resetDefuse()
		caller:EmitSound("npc/zombie/foot_slide" .. math.random(1, 3) .. ".wav", 75, math.random(90, 120), 1)
		self:Remove()
	end, DEFUSE_TIME, resetDefuse)
end

function ENT:Explode()
	if (CLIENT or self.ixExploded) then
		return
	end

	self.ixExploded = true

	local position = self:GetPos()
	local explosion = ents.Create("env_explosion")
	explosion:SetPos(position)
	explosion:SetOwner(self:GetOwner())
	explosion:Spawn()
	explosion:SetKeyValue("iMagnitude", "175")
	explosion:SetKeyValue("iRadiusOverride", "187.5")
	explosion:Fire("Explode", 0, 0)

	sound.Play("timebomb/exp.wav", position, 100, 100)
	sound.Play("timebomb/exp_add.wav", position, 100, 100)
	sound.Play("timebomb/exp_add_two.wav", position, 100, 100)

	self:Remove()
end

function ENT:SpawnFunction(client, trace)
	if (!trace.Hit) then
		return
	end

	local mine = ents.Create(self.ClassName)
	mine:SetPos(trace.HitPos + trace.HitNormal * 16)
	mine:Spawn()
	mine:Activate()

	return mine
end

if (CLIENT) then
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(tooltip)
		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText("Установленная сенсорная мина")
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText("Вы можете ее разминировать и получить оболочку, если у вас есть глушитель сенсорных устройств.")
		description:SizeToContents()
	end

	function ENT:Draw()
		self:DrawModel()
	end
end
