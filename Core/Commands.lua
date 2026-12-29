-- /gqsync (or /groupquestsync). Each command has a name in the game's language, and its
-- English name works too.
local _, ns = ...
local L = ns.L

local commands

local function help()
	ns:Print(L.COMMANDS)
	for _, command in ipairs(commands) do
		local name = command.name and " " .. command.name or ""
		print(("  |cffffd100/gqsync%s|r  %s"):format(name, command.help))
	end
end

commands = {
	{ help = L.HELP_TOGGLE, run = function() ns.Panel:Toggle() end },
	{ name = L.CMD_SCAN, english = "scan", help = L.HELP_SCAN, run = function() ns.Panel:Open() end },
	{ name = L.CMD_SOUND, english = "sound", help = L.HELP_SOUND, run = function()
		ns.db.sound = not ns.db.sound
		ns:Print(ns.db.sound and L.SOUND_ON or L.SOUND_OFF)
	end },
	{ name = L.CMD_REMEMBER, english = "memory", help = L.HELP_REMEMBER, run = function()
		ns.Sync:SetRemember(not ns.db.remember)
		ns.Panel:Update()
		ns:Print(ns.db.remember and L.REMEMBER_ON or L.REMEMBER_OFF)
	end },
	{ name = L.CMD_IGNORED, english = "ignored", help = L.HELP_IGNORED, run = function()
		ns.Sync:ForgetIgnored()
		ns:Print(L.NONE_IGNORED)
	end },
	{ name = L.CMD_MINIMAP, english = "minimap", help = L.HELP_MINIMAP, run = function() ns.Minimap:Toggle() end },
	{ name = L.CMD_RESET, english = "reset", help = L.HELP_RESET, run = function() ns.Panel:ResetPosition() end },
	{ name = L.CMD_HELP, english = "help", help = L.HELP_HELP, run = help },
}

local byName = { [""] = commands[1].run }
for _, command in ipairs(commands) do
	if command.english then byName[command.english] = command.run end
	if command.name then byName[command.name:lower()] = command.run end
end

SLASH_GROUPQUESTSYNC1 = "/gqsync"
SLASH_GROUPQUESTSYNC2 = "/groupquestsync"
SlashCmdList.GROUPQUESTSYNC = function(input)
	local run = byName[input:lower():match("^%s*(%S*)")] or help
	run()
end
