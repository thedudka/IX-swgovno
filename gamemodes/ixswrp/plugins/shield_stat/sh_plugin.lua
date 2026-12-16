local PLUGIN = PLUGIN

PLUGIN.name = "Shield Stat"
PLUGIN.author = ""
PLUGIN.description = "Adds regenerating shields for eligible factions."

ix.util.Include("meta/sh_player.lua", "shared")
ix.util.Include("cl_plugin.lua", "client")
ix.util.Include("sv_plugin.lua")
