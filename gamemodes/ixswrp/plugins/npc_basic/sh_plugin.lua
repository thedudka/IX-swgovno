local PLUGIN = PLUGIN

PLUGIN.name = "Basic NPC"
PLUGIN.author = ""
PLUGIN.description = "НПС уровня проходи не задерживайся"

if (SERVER) then
	AddCSLuaFile("cl_plugin.lua")
	ix.util.Include("sv_plugin.lua")
else
	ix.util.Include("cl_plugin.lua")
end

ix.command.Add("StatistShowLines", {
	description = "Показывает все разговоры для статистов.",
	adminOnly = true,
	OnRun = function(self, client)
		net.Start("ixNPCBasicShowLines")
			net.WriteTable(PLUGIN.templates or {})
		net.Send(client)
	end
})

ix.command.Add("StatistEditLines", {
	description = "Создание и редактирование разговоров для статистов.",
	adminOnly = true,
	OnRun = function(self, client)
		net.Start("ixNPCBasicEditLines")
			net.WriteTable(PLUGIN.templates or {})
		net.Send(client)
	end
})
