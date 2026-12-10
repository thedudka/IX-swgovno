ITEM.name = "Consumable"
ITEM.description = "A consumable item."
ITEM.model = Model("models/props_junk/watermelon01.mdl")
ITEM.width = 1
ITEM.height = 1
ITEM.dUses = 1
ITEM.AddStam = 0
ITEM.AddHealth = 0
ITEM.useTime = 0
ITEM.buffDuration = 30
ITEM.disallowCriticalState = false
ITEM.requireStatusEffect = false
ITEM.notifyStatusEffect = false

local function hasStatusEffects(item)
	return item.hasJug == true or item.hasSpeed == true or item.hasStamup == true or
		item.addJug == true or item.addSpeed == true or item.addStamup == true
end

local function getUses(item)
	return math.max(math.floor(tonumber(item:GetData("uses", item.dUses)) or item.dUses), 0)
end

local function consumeUse(item, worldEntity)
	local uses = getUses(item) - 1
	if (uses <= 0) then
		item:Remove()
		if (IsValid(worldEntity)) then
			worldEntity.ixIsSafe = true
			worldEntity:Remove()
		end
	else
		item:SetData("uses", uses)
	end
end

local function cancelItemTreatment(item)
	local treatment = item.ixFoodTreatment
	if (!treatment) then
		return
	end

	local client = treatment.client
	item.ixFoodTreatment = nil

	if (IsValid(client)) then
		local steamID = client:SteamID64()
		timer.Remove("ixFoodStandardWatch_" .. steamID)
		timer.Remove("ixFoodStandardComplete_" .. steamID)

		client:SetAction(false)
		client.ixFoodTreatment = nil
	end
end

local function isItemAvailable(item, inventoryID, worldEntity)
	if (IsValid(worldEntity)) then
		return worldEntity.ixItemID == item.id
	end

	local inventory = ix.item.inventories[inventoryID]
	return inventory and inventory:GetItemByID(item.id) == item
end

local function applyStatusEffects(target, item)
	if (!hasStatusEffects(item)) then
		return false
	end

	local plugin = ix.plugin.Get("status_effects")
	if (!plugin or !isfunction(plugin.ApplyItemBuffs)) then
		ErrorNoHalt("[base_ixswrp_consumable] The status_effects plugin is unavailable for item '" ..
			tostring(item.uniqueID) .. "'.\n")
		return false
	end

	if (!plugin:ApplyItemBuffs(target, item)) then
		ErrorNoHalt("[base_ixswrp_consumable] Failed to apply configured status effects for item '" ..
			tostring(item.uniqueID) .. "'.\n")
		return false
	end

	return true
end

local function startTreatment(item, client, target, targetEntity)
	if (client.ixFoodTreatment) then
		return false
	end

	if (!IsValid(client) or !client:Alive() or !item or
		!IsValid(target) or !target:IsPlayer() or !target:Alive() or
		(item.disallowCriticalState and target:InCriticalState())) then
		return false
	end

	local duration = math.max(tonumber(item.useTime) or 5, 0.1)
	if (target != client) then
		duration = duration * 0.5
	end
	local inventoryID = item.invID
	local worldEntity = item.entity
	local steamID = client:SteamID64()
	local watchTimer = "ixFoodStandardWatch_" .. steamID
	local completeTimer = "ixFoodStandardComplete_" .. steamID

	local function resetTreatment(player)
		player = player or client
		timer.Remove(watchTimer)
		timer.Remove(completeTimer)

		if (item and item.ixFoodTreatment and item.ixFoodTreatment.client == client) then
			item.ixFoodTreatment = nil
		end
		if (IsValid(player)) then
			player:SetAction(false)
			player.ixFoodTreatment = nil
		end
	end

	local function completeTreatment()
		if (!IsValid(client) or !client:Alive() or !item or
			!IsValid(target) or !target:IsPlayer() or !target:Alive() or
			(item.disallowCriticalState and target:InCriticalState()) or
			!isItemAvailable(item, inventoryID, worldEntity)) then
			resetTreatment()
			return
		end

		local health = math.min(target:Health() + math.max(tonumber(item.AddHealth) or 0, 0), target:GetMaxHealth())
		local healthChanged = health > target:Health()

		if (healthChanged) then
			target:SetHealth(health)
		end

		local staminaBefore = target:GetLocalVar("stm", 0)
		local addStam = math.max(tonumber(item.AddStam) or 0, 0)
		if (addStam > 0 and target.RestoreStamina) then
			target:RestoreStamina(addStam)
		end
		local staminaChanged = target:GetLocalVar("stm", 0) > staminaBefore

		if (isfunction(item.OnConsumableUsed)) then
			item:OnConsumableUsed(target)
		end

		local appliedStatusEffects = applyStatusEffects(target, item)
		if (appliedStatusEffects and item.notifyStatusEffect) then
			target:Notify("Temporary buff applied.")
		end

		if (item.useSound) then
			target:EmitSound(item.useSound)
		end

		consumeUse(item, worldEntity)

		if (isfunction(item.OnConsumableFinished)) then
			item:OnConsumableFinished(target)
		end

		resetTreatment()
	end

	client.ixFoodTreatment = true
	item.ixFoodTreatment = {client = client}

	timer.Create(watchTimer, 0.1, 0, function()
		if (!IsValid(client) or !client:Alive() or !isItemAvailable(item, inventoryID, worldEntity)) then
			resetTreatment()
		end
	end)

	if (targetEntity) then
		client:SetAction("Применение...", duration)
		client:DoStaredAction(targetEntity, completeTreatment, duration, resetTreatment)
	else
		client:SetAction("Применение...", duration)
		timer.Create(completeTimer, duration, 1, completeTreatment)
	end

	return false
end

function ITEM:OnTransferred(curInv, inventory)
	cancelItemTreatment(self)
end

function ITEM:OnDrop()
	cancelItemTreatment(self)
end

function ITEM:OnRemoved()
	cancelItemTreatment(self)
end

function ITEM:OnInstanced(invID, x, y, item)
	if (self:GetData("uses") == nil) then
		self:SetData("uses", self.dUses)
	end
end

if (CLIENT) then
	function ITEM:GetDescription()
		local uses = getUses(self)

		return self.description .. "\n\nОсталось использований: " .. uses .. "/" .. self.dUses
	end
end

function ITEM:OnCanUse(client)
	if (!IsValid(client) or !client:Alive() or !client:GetCharacter() or client.ixFoodTreatment) then
		return false
	end

	if (self.disallowCriticalState and client:InCriticalState()) then
		return false
	end

	if (self.requireStatusEffect and !hasStatusEffects(self)) then
		return false
	end

	return getUses(self) > 0
end

ITEM.functions.Use = {
	name = "Use",
	OnRun = function(item)
		local client = item.player
		if (!IsValid(client) or !item:OnCanUse(client)) then
			return false
		end

		return startTreatment(item, client, client)
	end,
	OnCanRun = function(item)
		return IsValid(item.player) and item:OnCanUse(item.player)
	end
}
