ITEM.base = "base_ixswrp_consumable"
ITEM.name = "Drink"
ITEM.category = "categoryDrink"
ITEM.useTime = 0
ITEM.useSound = "npc/barnacle/barnacle_gulp1.wav"
ITEM.disallowCriticalState = true

function ITEM:OnRegistered()
	self.functions.Use.name = "Выпить"
end
