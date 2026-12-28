-- /qsync (or /questsync)
local _, ns = ...

local commands = {}

commands[""] = function() ns.Panel:Toggle() end

function commands.son()
	ns.db.sound = not ns.db.sound
	ns:Print(ns.db.sound and "son activé." or "son coupé.")
end

function commands.ignorees()
	ns.Sync:ForgetIgnored()
	ns:Print("plus aucune quête n'est ignorée.")
end

function commands.reset() ns.Panel:ResetPosition() end

function commands.aide()
	ns:Print("commandes :")
	for _, line in ipairs({
		{ "", "ouvrir ou fermer la fenêtre" },
		{ " son", "activer ou couper le son de l'alerte" },
		{ " ignorees", "ne plus ignorer aucune quête" },
		{ " reset", "remettre la fenêtre à sa place" },
	}) do
		print(("  |cffffd100/qsync%s|r  %s"):format(line[1], line[2]))
	end
end

SLASH_QUESTSYNC1 = "/qsync"
SLASH_QUESTSYNC2 = "/questsync"
SlashCmdList.QUESTSYNC = function(input)
	local command = commands[input:lower():match("^%s*(%S*)")] or commands.aide
	command()
end
