ITEM.base = "base_drink"
ITEM.name = "Банка укрепляющей соды"
ITEM.model = "models/props_junk/PopCan01a.mdl"
ITEM.description = "Продукт пищевого гиганта в сфере консервированной воды Брин Индастриз®. Ходят слухи, что путем подкупов и шантажа, корпорация смогла получить разрешение на использование сомнительных препаратов в своей содовой воде. Но вам об этом лучше не думать - пейте с укрепляющим эффектом, как написано в рекламе этой банки."
ITEM.cost = 4
ITEM.dUses = 1
ITEM.rarity = 1
ITEM.AddStam = 25
ITEM.skin = 1
ITEM.AddHealth = 0
ITEM.addJug = true
ITEM.JugLevel = 1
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
