-- The texts of the addon, in English, or in French when the game is in French.
local _, ns = ...

local L = {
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
	IGNORED = "\"%s\" is ignored. /qsync %s to bring everything back.",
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
	-- The first one is shown in the help; the others work in every language
	CMD_SOUND = { "sound", "son" },
	CMD_IGNORED = { "ignored", "ignorees" },
	CMD_RESET = { "reset" },
	CMD_HELP = { "help", "aide" },
}

if GetLocale() == "frFR" then
	L.PRINT = "%s :|r %s"
	L.SOUND_ON = "son activé."
	L.SOUND_OFF = "son coupé."
	L.NONE_IGNORED = "plus aucune quête n'est ignorée."
	L.COMMANDS = "commandes :"
	L.HELP_TOGGLE = "ouvrir ou fermer la fenêtre"
	L.HELP_SOUND = "activer ou couper le son de l'alerte"
	L.HELP_IGNORED = "ne plus ignorer aucune quête"
	L.HELP_RESET = "remettre la fenêtre à sa place"
	L.HELP_HELP = "la liste des commandes"
	L.IGNORED = "« %s » est ignorée. /qsync %s pour tout remettre."
	L.IGNORE_TOOLTIP = "Ignorer cette quête"
	L.MISSING = "Manque à :"
	L.DONE = "Déjà rendue :"
	L.SHARE = "Partager"
	L.SENT = "Envoyée"
	L.NOT_PUSHABLE = "non partageable"
	L.NOT_IN_PARTY = "Vous n'êtes pas en groupe."
	L.MORE = "... et %d de plus."
	L.NO_ADDON = "Pas de réponse de l'addon chez : "
	L.IN_SYNC = "Tout le monde est synchro !"
	L.BLOCKED = "le jeu a refusé l'action. Partagez la quête depuis le journal."
	L.CMD_SOUND = { "son", "sound" }
	L.CMD_IGNORED = { "ignorees", "ignored" }
	L.CMD_HELP = { "aide", "help" }
end

ns.L = L
