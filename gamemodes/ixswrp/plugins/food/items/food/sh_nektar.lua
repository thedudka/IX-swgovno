ITEM.base = "base_drink"
ITEM.name = "Нектар"
ITEM.model = "models/myproject/mesh_0705.mdl"
ITEM.description = "Алтуннский нектар в удобной бумажной упаковке с трубочкой. Густой и питательный."
ITEM.cost = 4
ITEM.category = "Еда"
ITEM.dUses = 1
ITEM.AddStam = 30
ITEM.AddHealth = 5
ITEM.addSpeed = true
ITEM.addStamup = true
ITEM.SpeedLevel = 1
ITEM.StamupLevel = 2
ITEM.buffDuration = 100
ITEM.rarity = 2
ITEM.useSound = "npc/barnacle/barnacle_gulp1.wav"

function ITEM:OnRegistered()
	self.functions.Use.name = "Выпить"
end