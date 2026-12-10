ITEM.base = "base_drink"
ITEM.name = "Банка тонизирующей соды"
ITEM.model = "models/props_junk/PopCan01a.mdl"
ITEM.description = "Банка соды корпорации Брин Индастриз®. Корпорация, после поставок армии Клонов своей воды, стала расширять свой бизнес и вышла на коммерческий рынок. Качество не улучшилось, но теперь в воду подмешивают микстуры для разных эффектов от употребления. На этикетке написано, что вода обладает тонизирующим эффектом."
ITEM.cost = 4
ITEM.dUses = 1
ITEM.rarity = 1
ITEM.AddStam = 25
ITEM.AddHealth = 0
ITEM.addSpeed = true
ITEM.SpeedLevel = 1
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
