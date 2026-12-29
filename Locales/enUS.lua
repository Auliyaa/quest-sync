-- English: the language of the addon when the game's has no translation, and of
-- every text a translation leaves out.
--
-- To add a language: copy Locales/frFR.lua, name it after the game's locale (deDE,
-- esES, ...), translate every text, and add it to GroupQuestSync.toc. The tests check
-- that it has the same texts as this file, with the same %s and %d.
local _, ns = ...

ns.L = {
	PRINT = "%s:|r %s",
	SOUND_ON = "sound on.",
	SOUND_OFF = "sound off.",
	NONE_IGNORED = "no quest is ignored anymore.",
	COMMANDS = "commands:",
	HELP_TOGGLE = "open or close the window",
	HELP_SOUND = "turn the alert sound on or off",
	HELP_IGNORED = "stop ignoring every quest",
	HELP_RESET = "put the window back in its place",
	HELP_HELP = "list the commands",
	HELP_SCAN = "check now",
	HELP_REMEMBER = "alert only once per player and quest, or not",
	HELP_MINIMAP = "show or hide the minimap button",
	REMEMBER = "One alert per player",
	REMEMBER_TOOLTIP = "Alert only once per player and quest, even after a /reload. They are still listed in the window.",
	REMEMBER_ON = "one alert per player and quest.",
	REMEMBER_OFF = "alerts are no longer remembered.",
	MINIMAP_LEFT = "|cffffd100Left-click:|r check now",
	MINIMAP_RIGHT = "|cffffd100Right-click:|r open or close the window",
	MINIMAP_DRAG = "|cffffd100Drag:|r move this button",
	MINIMAP_SHOWN = "minimap button shown.",
	MINIMAP_HIDDEN = "minimap button hidden. /gqsync %s to bring it back.",
	IGNORED = "\"%s\" is ignored. /gqsync %s to bring everything back.",
	IGNORE_TOOLTIP = "Ignore this quest",
	MISSING = "Missing:",
	DONE = "Already turned in:",
	SHARE = "Share",
	SENT = "Sent",
	NOT_PUSHABLE = "can't be shared",
	NOT_IN_PARTY = "You are not in a party.",
	MORE = "... and %d more.",
	NO_ADDON = "No answer from the addon of: ",
	IN_SYNC = "Everyone is in sync!",
	BLOCKED = "the game blocked the action. Share the quest from the quest log.",
	-- The names of the commands. The English ones work in every language.
	CMD_SOUND = "sound",
	CMD_IGNORED = "ignored",
	CMD_RESET = "reset",
	CMD_SCAN = "scan",
	CMD_REMEMBER = "memory",
	CMD_MINIMAP = "minimap",
	CMD_HELP = "help",
}
