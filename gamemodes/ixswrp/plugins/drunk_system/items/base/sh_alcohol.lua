ITEM.base = "base_ixswrp_consumable"
ITEM.name = "Alcohol Base"
ITEM.description = "An alcoholic beverage."
ITEM.model = Model("models/props_junk/glassjug01.mdl")
ITEM.width = 1
ITEM.height = 1
ITEM.category = "Alcohol"
ITEM.dUses = 1
ITEM.DrunkAdd = 10
ITEM.useTime = 0
ITEM.useSound = "npc/barnacle/barnacle_gulp1.wav"

function ITEM:OnRegistered()
	self.functions.Use.name = "Выпить"
end

function ITEM:OnConsumableUsed(target)
	local character = target:GetCharacter()
	if (!character) then
		return
	end

	local currentDrunk = character:GetDrunk() or 0
	local drunkToAdd = math.max(tonumber(self.DrunkAdd) or 0, 0)
	local newDrunk = math.min(currentDrunk + drunkToAdd, 100)

	character:SetDrunk(newDrunk)

	if (newDrunk >= 100 and currentDrunk < 100) then
		target:Notify("Вы больше не можете стоять на ногах.")
		target:SetRagdolled(true, 60)
	elseif (newDrunk >= 65 and currentDrunk < 65) then
		target:Notify("Вы чувствуете, как ваш язык развязывается.")
	elseif (newDrunk >= 45 and currentDrunk < 45) then
		target:Notify("Вы чувствуете головокружение.")
	elseif (newDrunk >= 25 and currentDrunk < 25) then
		target:Notify("Вы чувствуете тепло, но ваше зрение размыто.")
	end
end