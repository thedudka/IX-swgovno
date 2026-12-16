ITEM.base = "base_drink"
ITEM.name = "Таблетки-стимуляторы"
ITEM.model = "models/drugs/pillbottle_krypton.mdl"
ITEM.description = "Данный препарат был разработан для солдат с целью предоставить им энергитическую кратковременную бодрость. При применении, субъект испытывает прилив сил, что позволяет сделать решающий бросок в критической ситуации."
ITEM.category = "Стимуляторы"
ITEM.cost = 4
ITEM.dUses = 1
ITEM.rarity = 4
ITEM.AddStam = 95
ITEM.AddHealth = 0
ITEM.addSpeed = true
ITEM.SpeedLevel = 3
ITEM.addStamup = true
ITEM.StamupLevel = 3
ITEM.addJug = true
ITEM.JugLevel = 2
ITEM.buffDuration = 120
ITEM.useSound = "npc/barnacle/barnacle_gulp1.wav"

function ITEM:OnRegistered()
	self.functions.Use.name = "Выпить"
end