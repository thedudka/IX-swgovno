local PLAYER = FindMetaTable("Player")

function PLAYER:HaveShield()
	return self:Team() == FACTION_COMMANDO
end
