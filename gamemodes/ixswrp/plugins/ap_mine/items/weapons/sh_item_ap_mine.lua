ITEM.name = "Заряженная сенсорная мина"
ITEM.description = "Противопехотное взрывное устройство с установкой в землю. Обладает очень прочным корпусом, непозволяющим уничтожить или взорвать ее иными методами, кроме детонации, происходящей при помощи установленного сенсора для обнаружения цели в очень небольшом радиусе. Очень хороша для сдерживания живой силы противника."
ITEM.model = "models/props/starwars/weapons/ap_mine.mdl"
ITEM.class = "ix_ap_mine"
ITEM.isWeapon = true
ITEM.weaponCategory = "explosive"
ITEM.category = "Взрывчатка"
ITEM.Damage = 175
ITEM.Radius = 3
ITEM.Firerate = 0
ITEM.width = 1
ITEM.height = 1
ITEM.rarity = 1

function ITEM:OnEquipWeapon(client, weapon)
	self:SetData("ammo", 1)
	weapon:SetClip1(1)
end
