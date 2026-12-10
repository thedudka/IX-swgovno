ITEM.base = "base_drink"
ITEM.name = "Банка насыщающей соды"
ITEM.model = "models/props_junk/PopCan01a.mdl"
ITEM.description = "Содовая вода корпорации Брин Индастриз®. Новая маркетинговая политика корпорации нацелена на привлечение новых покупателей путем добавления разных добавок, но вкус у нее все такой же отвратный. На банке написано, что вода обладает насыщающим эффектом."
ITEM.cost = 4
ITEM.dUses = 1
ITEM.rarity = 1
ITEM.AddStam = 25
ITEM.skin = 2
ITEM.AddHealth = 0
ITEM.addStamup = true
ITEM.StamupLevel = 1
ITEM.buffDuration = 350
ITEM.useSound = "npc/barnacle/barnacle_gulp1.wav"
ITEM.category = "Еда"

function ITEM:OnRegistered()
	self.functions.Use.name = "Выпить"
end

function ITEM:OnConsumableFinished(target)
	if (!IsValid(target) or !target:GetCharacter()) then
		return
	end

	local inventory = target:GetCharacter():GetInventory()
	local x, error = inventory:Add("emptycan")

	if (x) then
		return
	end

	if (error == "noFit") then
		ix.item.Spawn("emptycan", target)
		target:Notify("Инвентарь заполнен.")
	else
		ErrorNoHalt("[food] Failed to grant emptycan item: " .. tostring(error) .. "\n")
	end
end
