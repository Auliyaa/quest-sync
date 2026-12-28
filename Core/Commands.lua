-- /qsync (or /questsync)
local _, ns = ...
local L = ns.L

local commands = {}

local function help()
	ns:Print(L.COMMANDS)
	for _, command in ipairs(commands) do
		local name = command.names[1] and " " .. command.names[1] or ""
		print(("  |cffffd100/qsync%s|r  %s"):format(name, command.help))
	end
end

commands = {
	{ names = {}, help = L.HELP_TOGGLE, run = function() ns.Panel:Toggle() end },
	{ names = L.CMD_SOUND, help = L.HELP_SOUND, run = function()
		ns.db.sound = not ns.db.sound
		ns:Print(ns.db.sound and L.SOUND_ON or L.SOUND_OFF)
	end },
	{ names = L.CMD_IGNORED, help = L.HELP_IGNORED, run = function()
		ns.Sync:ForgetIgnored()
		ns:Print(L.NONE_IGNORED)
	end },
	{ names = L.CMD_RESET, help = L.HELP_RESET, run = function() ns.Panel:ResetPosition() end },
	{ names = L.CMD_HELP, help = L.HELP_HELP, run = help },
}

local byName = { [""] = commands[1].run }
for _, command in ipairs(commands) do
	for _, name in ipairs(command.names) do byName[name] = command.run end
end

SLASH_QUESTSYNC1 = "/qsync"
SLASH_QUESTSYNC2 = "/questsync"
SlashCmdList.QUESTSYNC = function(input)
	local run = byName[input:lower():match("^%s*(%S*)")] or help
	run()
end
