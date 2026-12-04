AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_gmodentity"
ENT.PrintName = "Detpack"
ENT.Category = "Helix"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.bNoPersist = true
ENT.Holdable = true

local DETPACK_MODEL = "models/props/starwars/weapons/lasertrap.mdl"
local DETPACK_ITEM_ID = "item_detpack"
local DEFUSE_KIT_ITEM_ID = "defusekit"
local DEFUSE_TIME = 5

local function getFactionGroup(client)
	if (client:IsNeutral()) then
		return "neutral"
	elseif (client:IsRepublic()) then
		return "republic"
	elseif (client:IsCIS()) then
		return "cis"
	end
end

function ENT:Initialize()
	if (CLIENT) then
		return
	end

	self:SetModel(DETPACK_MODEL)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)
	self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	self:SetUseType(SIMPLE_USE)
	self:SetHealth(50)
	self:SetTakeDamage(DAMAGE_YES)

	local physObj = self:GetPhysicsObject()

	if (IsValid(physObj)) then
		physObj:SetMass(9)
		physObj:EnableMotion(true)
		physObj:Wake()
	end
end

function ENT:ConfigurePlacement(mode, anchor, surfacePosition, surfaceNormal, faction)
	if (faction != "republic" and faction != "cis" and faction != "neutral") then
		return false
	end

	self.placementMode = mode
	self.anchorEntity = anchor
	self.detpackFaction = faction
	self:SetNW2String("detpackFaction", faction)

	local physObj = self:GetPhysicsObject()

	if (surfacePosition and surfaceNormal) then
		self.ixDetpackSurfacePosition = surfacePosition
		self.ixDetpackSurfaceNormal = surfaceNormal:GetNormalized()

		if (IsValid(anchor)) then
			self.ixDetpackAnchorEffectPosition = anchor:WorldToLocal(
				surfacePosition + self.ixDetpackSurfaceNormal * 8
			)
		end
	end

	if (mode == "world") then
		self.ixDetpackAnchored = true

		if (IsValid(physObj)) then
			physObj:EnableMotion(false)
			physObj:Sleep()
		end

		return true
	elseif (mode == "door" and IsValid(anchor)) then
		self.ixDetpackAnchored = true
		local position = self:GetPos()
		local angles = self:GetAngles()

		self:PhysicsDestroy()
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_BBOX)
		self:SetParent(anchor)
		self:SetLocalPos(anchor:WorldToLocal(position))
		self:SetLocalAngles(anchor:WorldToLocalAngles(angles))

		return true
	elseif ((mode == "npc" or mode == "vehicle") and IsValid(anchor)) then
		self.ixDetpackAnchored = true
		local position = self:GetPos()
		local angles = self:GetAngles()

		self:PhysicsDestroy()
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_BBOX)
		self:SetParent(anchor)
		self:SetLocalPos(anchor:WorldToLocal(position))
		self:SetLocalAngles(anchor:WorldToLocalAngles(angles))

		if (mode == "npc" and IsValid(self.placer)) then
			if (isfunction(anchor.AddEntityRelationship)) then
				anchor:AddEntityRelationship(self.placer, D_HT, 99)
			end

			if (isfunction(anchor.SetRelationshipMemory) and VJ
			and VJ.MEM_OVERRIDE_DISPOSITION) then
				anchor:SetRelationshipMemory(self.placer, VJ.MEM_OVERRIDE_DISPOSITION, D_HT)
			end

			if (isfunction(anchor.ForceSetEnemy)) then
				anchor:ForceSetEnemy(self.placer, true)
			elseif (isfunction(anchor.SetEnemy)) then
				anchor:SetEnemy(self.placer)

				if (isfunction(anchor.UpdateEnemyMemory)) then
					anchor:UpdateEnemyMemory(self.placer, self.placer:GetPos())
				end
			end
		end

		return true
	elseif ((mode == "prop" or mode == "container") and IsValid(anchor)) then
		self.ixDetpackConstraint = constraint.Weld(self, anchor, 0, 0, 0, 0, true, false)

		if (!IsValid(self.ixDetpackConstraint)) then
			return false
		end

		self.ixDetpackAnchored = true

		if (IsValid(physObj)) then
			physObj:Wake()
		end

		return true
	elseif (mode == "free") then
		self:SetCollisionGroup(COLLISION_GROUP_NONE)

		if (IsValid(physObj)) then
			physObj:EnableMotion(true)
			physObj:Wake()
		end

		return true
	end

	return false
end

function ENT:CanBePickedUpBy(client)
	if (!IsValid(client) or !client:IsPlayer() or !client:GetCharacter()) then
		return false
	end

	local faction = getFactionGroup(client)

	return faction and self:CanRemoteDetonate(faction) or false
end

function ENT:Use(activator, caller)
	if (!IsValid(caller) or !caller:IsPlayer() or !caller:GetCharacter()
		or IsValid(self.ixDefusingClient)) then
		return
	end

	if (self:CanBePickedUpBy(caller)) then
		caller:PerformInteraction(ix.config.Get("itemPickupTime", 0.5), self, function(client)
			if (!IsValid(self) or !self:CanBePickedUpBy(client)) then
				return false
			end

			local character = client:GetCharacter()
			local inventory = character and character:GetInventory()

			if (!inventory) then
				return false
			end

			local x, error = inventory:Add(DETPACK_ITEM_ID)

			if (!x) then
				if (error == "noFit") then
					client:Notify("Инвентарь полон!")
				else
					client:Notify("Не удалось подобрать взрывпакет.")
					ErrorNoHalt("[detpack] Failed to add detpack item to inventory: " .. tostring(error) .. "\n")
				end

				return false
			end

			client:EmitSound("npc/zombie/foot_slide" .. math.random(1, 3) .. ".wav", 75, math.random(90, 120), 1)
			self.ixInteractionDirty = true
			self:Remove()

			return false
		end)

		return
	end

	local character = caller:GetCharacter()
	local inventory = character:GetInventory()
	local detpackItem = ix.item.list[DETPACK_ITEM_ID]

	if (!inventory) then
		caller:Notify("Инвентарь недоступен.")
		return
	end

	if (!inventory:HasItem(DEFUSE_KIT_ITEM_ID)) then
		caller:Notify("У вас нет набора для разминирования!")
		return
	end

	if (!detpackItem) then
		caller:Notify("Предмет взрывпакета не зарегистрирован.")
		ErrorNoHalt("[detpack] Defuse item is not registered: "
			.. DETPACK_ITEM_ID .. "\n")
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

		local x, addError = inventory:Add(detpackItem.uniqueID)

		if (!x) then
			resetDefuse()

			if (addError == "noFit") then
				caller:Notify("Инвентарь полон!")
			else
				caller:Notify("Не удалось получить взрывпакет.")
				ErrorNoHalt("[detpack] Failed to add defused detpack item: "
					.. tostring(addError) .. "\n")
			end

			return
		end

		resetDefuse()
		caller:EmitSound("npc/zombie/foot_slide" .. math.random(1, 3) .. ".wav", 75, math.random(90, 120), 1)
		self:Remove()
	end, DEFUSE_TIME, resetDefuse)
end

function ENT:OnTakeDamage(damageInfo)
	if (CLIENT or self.ixDetpackDetonated or self.ixDetpackDestroying) then
		return
	end

	if (damageInfo:IsDamageType(DMG_BLAST)) then
		self:Detonate(damageInfo:GetAttacker())
		return
	end

	self:SetHealth(self:Health() - damageInfo:GetDamage())

	if (self:Health() <= 0) then
		self.ixDetpackDestroying = true

		local position = self:LocalToWorld(self:OBBCenter())
		local effect = EffectData()
		effect:SetStart(position)
		effect:SetOrigin(position)
		effect:SetScale(3)
		self:EmitSound("physics/metal/metal_box_break1.wav")
		util.Effect("GlassImpact", effect)
		self:Remove()
	end
end

function ENT:CanRemoteDetonate(faction)
	local detpackFaction = self.detpackFaction or self:GetNW2String("detpackFaction", "")

	if (self.ixDetpackDetonated or !detpackFaction) then
		return false
	end

	return faction == "neutral" or detpackFaction == "neutral"
		or faction == detpackFaction
end

function ENT:Detonate(attacker)
	if (CLIENT or self.ixDetpackDetonated) then
		return
	end

	self.ixDetpackDetonated = true
	self.ixDetpackDetonating = true

	local position = self:GetPos()
	local anchor = self.anchorEntity
	local mode = self.placementMode
	local effectPosition = position

	if (IsValid(anchor) and self.ixDetpackAnchorEffectPosition) then
		effectPosition = anchor:LocalToWorld(self.ixDetpackAnchorEffectPosition)
	elseif (mode == "world" and self.ixDetpackSurfacePosition and self.ixDetpackSurfaceNormal) then
		effectPosition = self.ixDetpackSurfacePosition + self.ixDetpackSurfaceNormal * 8
	end

	local finalAttacker = IsValid(attacker) and attacker or self
	if (mode == "npc" and IsValid(anchor)) then
		anchor:SetHealth(anchor:Health() - 250)
	elseif (mode == "vehicle" and IsValid(anchor)) then
		if (isfunction(anchor.GetHP) and isfunction(anchor.SetHP)) then
			anchor:SetHP(anchor:GetHP() - 500)
		elseif (isfunction(anchor.Health) and isfunction(anchor.SetHealth)) then
			anchor:SetHealth(anchor:Health() - 500)
		else
			ErrorNoHalt("[detpack] Cannot subtract vehicle health: health methods are unavailable.\n")
		end
	end

	util.BlastDamage(self, finalAttacker, position, 200, 250)
	util.ScreenShake(position, 5, 5, 0.5, 500)

	sound.Play("timebomb/exp.wav", effectPosition, 100, 100)
	sound.Play("timebomb/exp_add.wav", effectPosition, 100, 100)
	sound.Play("timebomb/exp_add_two.wav", effectPosition, 100, 100)

	local effectData = EffectData()
	effectData:SetStart(effectPosition)
	effectData:SetOrigin(effectPosition)
	effectData:SetScale(1.4)
	effectData:SetRadius(175)
	effectData:SetMagnitude(200)
	util.Effect("Explosion", effectData, true, true)
	util.Effect("HelicopterMegaBomb", effectData, true, true)

	self:Remove()
end

function ENT:OnRemove()
	if (IsValid(self.ixDetpackConstraint)) then
		self.ixDetpackConstraint:Remove()
	end
end

if (CLIENT) then
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(tooltip)
		local canPickUp = self:CanBePickedUpBy(LocalPlayer())

		local name = tooltip:AddRow("name")
		name:SetImportant()
		name:SetText("Установленный взрывпакет")
		name:SizeToContents()

		local description = tooltip:AddRow("description")
		description:SetText(canPickUp
			and "Он принадлежит вашей фракции. Вы можете его спокойно взять."
			or "Вам лучше бежать или разминировать его при помощи глушителя сенсорных устройств.")
		description:SizeToContents()
	end

	function ENT:Draw()
		self:DrawModel()
	end
end
