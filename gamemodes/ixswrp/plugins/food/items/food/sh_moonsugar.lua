ITEM.base = "base_drink"
ITEM.name = "Коррелианский сахар"
ITEM.model = "models/crystalgun/crystalgun.mdl"
ITEM.skin = 5
ITEM.description = "Кристалл необычного вещества, сделанного на основе растений с планеты Кореллия. При употреблении, назально или вовнутрь, сильно притупляет боль, чем любят пользоваться наемники со всей Галактики во время боев. Является контрабандой и запрещен на всей территории Республики."
ITEM.category = "Стимуляторы"
ITEM.cost = 4
ITEM.dUses = 1
ITEM.rarity = 4
ITEM.AddStam = 20
ITEM.AddHealth = 0
ITEM.addSpeed = true
ITEM.SpeedLevel = 2
ITEM.addStamup = true
ITEM.StamupLevel = 1
ITEM.addJug = true
ITEM.JugLevel = 3
ITEM.buffDuration = 120
ITEM.useSound = "npc/barnacle/barnacle_gulp1.wav"

function ITEM:OnRegistered()
	self.functions.Use.name = "Выпить"
end