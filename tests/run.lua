-- Run from the repository root: lua5.1 tests/run.lua
-- Runs several fake game clients side by side, each with the real addon files, and
-- lets them exchange messages like a real party.

local failures, checks = 0, 0
local function check(condition, message)
	checks = checks + 1
	if not condition then
		failures = failures + 1
		io.write("FAIL  ", message, "\n")
	end
end

local SECRET = {}
local TITLES = { [101] = "Les kobolds", [102] = "Hogger", [103] = "Secret de famille", [104] = "Déjà vu" }
local PUSHABLE = { [101] = true, [102] = true, [104] = true }

local now, players

local function newFrame()
	local frame = { scripts = {}, events = {}, shown = true }
	local methods = {}
	function methods:SetScript(name, fn) self.scripts[name] = fn end
	function methods:RegisterEvent(name) self.events[name] = true end
	function methods:UnregisterEvent(name) self.events[name] = nil end
	function methods:SetShown(shown) self.shown = shown and true or false end
	function methods:Show() self.shown = true end
	function methods:Hide()
		self.shown = false
		if self.scripts.OnHide then self.scripts.OnHide(self) end
	end
	function methods:IsShown() return self.shown end
	function methods:SetText(text) self.text = text end
	function methods:SetEnabled(enabled) self.enabled = enabled end
	function methods:GetPoint() return "TOP", nil, "TOP", 1, 2 end
	function methods:SetChecked(checked) self.checked = checked and true or false end
	function methods:GetChecked() return self.checked end
	function methods:CreateFontString() return newFrame() end
	function methods:CreateTexture() return newFrame() end
	function methods:GetWidth() return 140 end
	function methods:GetCenter() return 1000, 800 end
	function methods:GetEffectiveScale() return 1 end
	function methods:SetPoint(...) self.point = { ... } end
	return setmetatable(frame, { __index = function(_, key)
		return methods[key] or function() end
	end })
end

local function fire(player, event, ...)
	for _, frame in ipairs(player.frames) do
		if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
	end
end

-- options: quests = { id, ... }, done = { [id] = true }, addon = false, near = false,
-- locale = "enUS", realm = "...", short = true (UnitName gives only the first word),
-- blind = true (near, but the game doesn't know their quests yet)
local function newPlayer(name, options)
	local player = { name = name, guid = "Player-1-" .. name, quests = options.quests or {}, done = options.done or {},
		addon = options.addon ~= false, near = options.near ~= false, connected = true,
		realm = options.realm, short = options.short, blind = options.blind,
		frames = {}, rows = {}, printed = {}, shared = {}, sent = 0, sounds = 0 }
	if not player.addon then return player end

	local env = setmetatable({}, { __index = _G })
	env._G = env
	local function others()
		local list = {}
		for _, other in ipairs(players) do if other ~= player then list[#list + 1] = other end end
		return list
	end
	local function unit(id)
		if id == "player" then return player end
		return others()[tonumber(id:match("^party(%d)$"))]
	end
	local function has(who, id)
		for _, quest in ipairs(who.quests) do if quest == id then return true end end
		return false
	end
	env.GroupQuestSyncDB = options.db
	env.UIParent, env.GameTooltip, env.SlashCmdList, env.Minimap = newFrame(), newFrame(), {}, newFrame()
	env.GetCursorPosition = function() return 1000, 900 end -- right above the minimap
	env.LE_PARTY_CATEGORY_HOME = 1
	env.SOUNDKIT = { IG_PLAYER_INVITE = 880 }
	env.PlaySound = function(id) assert(id == 880) player.sounds = player.sounds + 1 end
	env.print = function(text) player.printed[#player.printed + 1] = text end
	env.CreateFrame = function(_, frameName, parent)
		local frame = newFrame()
		player.frames[#player.frames + 1] = frame
		if frameName then env[frameName] = frame end
		if parent and parent == env.GroupQuestSyncPanel then player.rows[#player.rows + 1] = frame end
		return frame
	end
	env.issecretvalue = function(value) return value == SECRET end
	env.GetTime = function() return now end
	env.InCombatLockdown = function() return player.combat or false end
	env.IsInGroup = function() return #players > 1 end
	env.IsInRaid = function() return player.raid or false end
	env.GetNumSubgroupMembers = function() return #players - 1 end
	env.UnitGUID = function(id) return player.secrets and SECRET or unit(id).guid end
	env.GetLocale = function() return options.locale or "frFR" end
	env.UnitName = function(id)
		local who = unit(id)
		return who.short and who.name:match("^%S+") or who.name, who.realm
	end
	env.GetUnitName = function(id, showRealm)
		local who = unit(id)
		return who.name .. (showRealm and who.realm and "-" .. who.realm or "")
	end
	env.UnitFullName = function(id) return unit(id).name, unit(id).realm end
	env.UnitIsConnected = function(id) return unit(id).connected end
	env.UnitIsVisible = function(id) return unit(id).near end
	env.C_Timer = { NewTicker = function(_, callback) player.tick = callback end }
	env.C_QuestLog = {
		GetNumQuestLogEntries = function() return #player.quests + 2, #player.quests end,
		GetInfo = function(i)
			if i == 1 then return { isHeader = true, title = "Elwynn", questID = 0 } end
			if i == 2 then return { isHidden = true, title = "Interne", questID = 999 } end
			local id = player.quests[i - 2]
			return id and { questID = id, title = TITLES[id] or "Quête " .. id }
		end,
		GetLogIndexForQuestID = function(id)
			for i, quest in ipairs(player.quests) do if quest == id then return i + 2 end end
		end,
		IsOnQuest = function(id) return has(player, id) end,
		-- The game only knows about players nearby
		IsUnitOnQuest = function(id, quest) return unit(id).near and not unit(id).blind and has(unit(id), quest) end,
		IsQuestFlaggedCompleted = function(id) return player.done[id] or false end,
		IsPushableQuest = function(id) return PUSHABLE[id] or false end,
	}
	env.QuestLogPushQuest = function(index) player.shared[#player.shared + 1] = player.quests[index - 2] end
	env.C_ChatInfo = {
		RegisterAddonMessagePrefix = function(prefix) assert(#prefix <= 16) end,
		InChatMessagingLockdown = function() return player.lockdown or false end,
		SendAddonMessage = function(prefix, text, channel)
			assert(channel == "PARTY" and #text <= 255, "bad message")
			player.sent = player.sent + 1
			for _, other in ipairs(players) do -- the sender hears it too
				if other.addon and other.connected then fire(other, "CHAT_MSG_ADDON", prefix, text, channel, name) end
			end
		end,
	}

	local ns = {}
	player.ns, player.env = ns, env
	for line in io.lines("GroupQuestSync.toc") do
		local path = line:match("^(%a[%w\\]*%.lua)%s*$")
		if path then
			local chunk = assert(loadfile((path:gsub("\\", "/"))))
			setfenv(chunk, env)("GroupQuestSync", ns)
		end
	end
	player.load = function() fire(player, "ADDON_LOADED", "GroupQuestSync") end
	player.slash = function(text) env.SlashCmdList.GROUPQUESTSYNC(text) end
	player.open = function() return env.GroupQuestSyncPanel.shown end
	player.panel = function() return env.GroupQuestSyncPanel end
	player.minimap = function() return env.GroupQuestSyncMinimapButton end
	-- The last message printed that contains this text
	player.said = function(text)
		for i = #player.printed, 1, -1 do
			if player.printed[i]:find(text, 1, true) then return player.printed[i] end
		end
	end
	-- The rows shown, in order (the close button is a child of the panel too)
	player.visible = function()
		local list = {}
		if not player.open() then return list end
		for _, row in ipairs(player.rows) do
			if rawget(row, "entry") and row.shown then list[#list + 1] = row end
		end
		return list
	end
	return player
end

local function party(...)
	now, players = 0, {}
	for _, player in ipairs({ ... }) do players[#players + 1] = player end
	for _, player in ipairs(players) do if player.addon then player.load() end end
	for _, player in ipairs(players) do if player.addon then fire(player, "GROUP_ROSTER_UPDATE") end end
end

local function advance(seconds)
	for _ = 5, seconds, 5 do
		now = now + 5
		for _, player in ipairs(players) do if player.addon and player.connected then player.tick() end end
	end
end

-- Everyone in sync ------------------------------------------------------------

local a, b, c
a = newPlayer("Crousty", { quests = { 101, 102 } })
b = newPlayer("Roflan", { quests = { 102, 101 } })
c = newPlayer("Flette", { quests = { 101, 102 } })
party(a, b, c)
local hello = a.sent
advance(120)
check(not a.open() and not b.open() and not c.open(), "no alert when in sync")
check(a.sent == hello, "and no message either")
a.slash("")
check(a.open() and a.panel().footer.text == "Tout le monde est synchro !", "the window says so")

-- A missing quest -------------------------------------------------------------

b = newPlayer("Roflan", { quests = { 101 } })
a = newPlayer("Crousty", { quests = { 101, 102 } })
c = newPlayer("Flette", { quests = { 101, 102 } })
party(a, b, c)
advance(10)
check(not a.open(), "time is left to accept the quest")
advance(15)
check(a.open() and c.open() and not b.open(), "those who have the quest are told")
local rows = a.visible()
check(#rows == 1 and rows[1].title.text == "Hogger", "the right quest")
check(rows[1].who.text:find("Manque à :|r Roflan$"), "and the right player")
check(a.sounds == 1 and rows[1].share.shown and rows[1].share.enabled, "with a sound and a share button")
advance(120)
check(a.sounds == 1, "the alert is raised once")

rows[1].share.scripts.OnClick()
check(#a.shared == 1 and a.shared[1] == 102, "shares the right quest")
check(rows[1].share.enabled == false and rows[1].share.text == "Envoyée", "not twice in a row")
advance(10)
check(a.visible()[1].share.enabled, "but again later")
b.quests = { 101, 102 }
advance(5)
check(not a.open(), "closes by itself once settled")

-- Closed by hand, it stays closed until there is news
b.quests = {}
advance(25)
check(a.open() and #a.visible() == 2, "two quests are missing now")
a.panel():Hide()
advance(60)
check(not a.open(), "stays closed")
a.quests = { 101, 102, 103 }
advance(25)
check(a.open(), "opens again for another quest")
for _, row in ipairs(a.visible()) do
	if row.entry.id == 103 then
		check(not row.share.shown and row.note.text == "non partageable", "no button when it can't be shared")
	end
end
check(#a.visible() == 3, "three rows")

-- Turned in -------------------------------------------------------------------

a = newPlayer("Crousty", { quests = { 104 } })
b = newPlayer("Roflan", { quests = {}, done = { [104] = true } })
party(a, b)
advance(60)
check(not a.open(), "no alert for a quest already turned in")
a.slash("")
check(a.visible()[1].who.text:find("Déjà rendue :|r Roflan"), "but the window shows it")
advance(10)
check(a.open(), "a window opened by hand stays open")

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Roflan", { quests = { 101 } })
party(a, b)
advance(30)
b.quests, b.done = {}, { [101] = true }
fire(b, "QUEST_TURNED_IN", 101, 0, 0)
advance(120)
check(not a.open(), "turning a quest in before the others raises nothing")

-- Far away, offline, without the addon ----------------------------------------

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Roflan", { quests = { 101 }, near = false })
party(a, b)
advance(120)
check(not a.open(), "a far away player who has the quest")
b.quests = {}
advance(60)
check(a.open(), "a far away player who doesn't")

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Bob", { quests = {}, addon = false, near = false })
party(a, b)
advance(60)
check(not a.open(), "nothing is known of a far away player without the addon")
a.slash("")
check(a.panel().footer.text:find("Bob"), "the window names them")
a.panel():Hide()
b.near = true
advance(30)
check(a.open(), "but the game knows when they are near")

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Roflan", { quests = {} })
party(a, b)
b.connected = false
advance(60)
check(not a.open(), "offline players are left out")

-- Combat, restrictions, raids -------------------------------------------------

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Roflan", { quests = {} })
party(a, b)
a.combat = true
advance(60)
check(not a.open(), "no alert while fighting")
a.combat = false
advance(5)
check(a.open(), "it comes after the fight")

a = newPlayer("Crousty", { quests = { 101 } })
party(a, b)
a.lockdown, a.secrets = true, true
local sent = a.sent
advance(60)
check(not a.open() and a.sent == sent, "silent when the game hides everything")

a = newPlayer("Crousty", { quests = { 101 } })
party(a, b)
a.raid = true
advance(60)
check(not a.open(), "raids are left out")

a = newPlayer("Crousty", { quests = { 101 } })
party(a)
advance(60)
check(not a.open() and a.sent == 0, "nothing happens alone")
a.slash("")
check(a.panel().footer.text:find("pas en groupe"), "the window says why")

-- Many quests, with long ids --------------------------------------------------

local many = {}
for i = 1, 40 do many[i] = 99000 + i end
a = newPlayer("Crousty", { quests = many })
b = newPlayer("Roflan", { quests = {} })
party(a, b)
sent = a.sent
advance(60)
check(#a.visible() == 8 and a.panel().footer.text == "... et 32 de plus.", "a long list is cut")
check(a.sent - sent <= 10, "few messages are sent")

-- Ignored quests and commands -------------------------------------------------

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Roflan", { quests = {} })
party(a, b)
advance(30)
a.visible()[1].ignore.scripts.OnClick()
check(not a.open(), "an ignored quest closes the alert")
local db = a.env.GroupQuestSyncDB
a = newPlayer("Crousty", { quests = { 101 }, db = db })
party(a, b)
advance(60)
check(not a.open(), "and is still ignored after a reload")
a.slash("ignorees")
advance(30)
check(not a.open(), "until told otherwise, without a second alert for the same player")
a.slash("")
check(#a.visible() == 1, "but it is listed again")
a.slash("son")
check(a.ns.db.sound == false, "sound off")
for _, command in ipairs({ "aide", "reset", "", "", "SON", "nonsense" }) do
	check(pcall(a.slash, command), "/gqsync " .. command .. " fails")
end
check(pcall(fire, a, "CHAT_MSG_ADDON", "GroupQuestSync", "garbage", "PARTY", "x"), "garbage is ignored")
check(pcall(fire, a, "CHAT_MSG_ADDON", SECRET, SECRET, "PARTY", "x"), "secret messages are ignored")

-- Names in two words ---------------------------------------------------------

a = newPlayer("Frost Winterborn", { quests = { 101 } })
b = newPlayer("Roflan Dubois", { quests = {} })
c = newPlayer("Ash Ombrelune", { quests = {}, short = true, realm = "Ailleurs" })
party(a, b, c)
advance(30)
check(a.visible()[1].who.text:find("Manque à :|r Roflan Dubois, Ash Ombrelune$"), "full names are shown")
local d = newPlayer("Bob Sansaddon", { quests = {}, addon = false, near = false, short = true })
a = newPlayer("Frost Winterborn", { quests = {} })
party(a, d)
a.slash("")
check(a.panel().footer.text:find("Bob Sansaddon$"), "in the footer too")

-- In English ------------------------------------------------------------------

a = newPlayer("Crousty", { quests = { 101, 103 }, locale = "enUS" })
b = newPlayer("Roflan", { quests = {}, done = { [101] = true } })
party(a, b)
advance(30)
rows = a.visible()
check(a.open() and #rows == 2, "the alert in English")
check(rows[1].who.text:find("Missing:|r Roflan$") and rows[1].note.text == "can't be shared", "missing, in English")
check(rows[2].who.text:find("Already turned in:|r Roflan$"), "turned in, in English")
rows[1].ignore.scripts.OnClick()
check(a.printed[#a.printed]:find('"Secret de famille" is ignored. /gqsync ignored'), "ignoring, in English")
a.slash("help")
check(a.said("|cff80c0ffGroup Quest Sync:|r commands:"), "the help, in English")
check(a.said("/gqsync sound|r  turn the alert sound on or off"), "with English commands")
check(a.said("/gqsync scan|r  check now") and a.said("/gqsync memory|r"), "and the new ones")
a.slash("sound")
check(a.ns.db.sound == false and a.printed[#a.printed]:find("sound off"), "sound off, in English")
a.slash("son")
check(a.ns.db.sound == false and a.said("commands:"), "French names are for a game in French")
a.slash("ignored")
check(a.printed[#a.printed]:find("no quest is ignored anymore"), "nothing ignored, in English")
a = newPlayer("Crousty", { quests = {}, locale = "enUS" })
party(a)
a.slash("")
check(a.panel().footer.text == "You are not in a party.", "the footer, in English")
a = newPlayer("Crousty", { quests = {} })
party(a)
a.slash("aide")
check(a.said("|cff80c0ffGroup Quest Sync :|r commandes :"), "the help, in French")
check(a.said("/gqsync son|r  activer ou couper le son de l'alerte"), "with French commands")
check(a.said("/gqsync verifier|r  vérifier maintenant") and a.said("/gqsync memoire|r"), "and the new ones")
a.printed = {}
a.slash("help")
check(a.said("commandes :"), "English commands work in French")

-- One alert per player -------------------------------------------------------

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Roflan", { quests = {} })
party(a, b)
advance(30)
check(a.open() and a.sounds == 1 and a.panel().remember.checked, "alerts are remembered by default")
b.quests = { 101 }
advance(10)
b.quests = {}
advance(60)
check(a.sounds == 1, "no second alert when they lose the quest again")
db = a.env.GroupQuestSyncDB
a = newPlayer("Crousty", { quests = { 101 }, db = db })
party(a, b)
advance(60)
check(not a.open() and a.sounds == 0, "nor after a reload")
a.slash("")
check(#a.visible() == 1 and a.visible()[1].who.text:find("Roflan$"), "but they are still listed")
a.panel():Hide()
a.quests = {}
fire(a, "QUEST_REMOVED", 101)
advance(10)
a.quests = { 101 }
advance(30)
check(a.open() and a.sounds == 1, "a quest taken again is worth a new alert")

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Roflan", { quests = {} })
party(a, b)
a.slash("")
a.panel().remember:SetChecked(false)
a.panel().remember.scripts.OnClick(a.panel().remember)
check(a.ns.db.remember == false, "the box can be unchecked")
a.panel():Hide()
advance(30)
check(a.open() and a.sounds == 1, "the alert still comes once")
b.quests = { 101 }
advance(10)
b.quests = {}
advance(30)
check(a.sounds == 2, "and again when it changes, as before")
a.slash("memoire")
check(a.ns.db.remember and a.said("une seule alerte"), "/gqsync memoire checks it again")

-- Coming closer ---------------------------------------------------------------

a = newPlayer("Crousty", { quests = { 101 } })
b = newPlayer("Bob", { quests = { 101 }, addon = false })
party(a, b)
advance(30)
b.near = false
advance(30)
b.near, b.blind = true, true -- seen, but the game doesn't know their quests yet
advance(60)
check(not a.open(), "no alert while the game catches up on a player coming closer")

-- Minimap button --------------------------------------------------------------

a = newPlayer("Crousty", { quests = { 101, 102 } })
b = newPlayer("Roflan", { quests = { 101, 102 } })
party(a, b)
local button = a.minimap()
check(button and button.shown, "there is a minimap button")
sent = a.sent
button.scripts.OnClick(button, "LeftButton")
check(a.open() and a.sent > sent and a.panel().footer.text == "Tout le monde est synchro !", "left-click checks now")
button.scripts.OnClick(button, "LeftButton")
check(a.open(), "and again, without closing")
button.scripts.OnClick(button, "RightButton")
check(not a.open(), "right-click closes")
button.scripts.OnClick(button, "RightButton")
check(a.open(), "and opens")
button.scripts.OnDragStart(button)
button.scripts.OnUpdate(button)
button.scripts.OnDragStop(button)
check(math.abs(a.ns.db.minimap.angle - 90) < 0.01 and math.abs(button.point[4]) < 0.01 and button.point[5] > 0, "it can be moved")
a.slash("minimap")
check(not button.shown and a.ns.db.minimap.hidden and a.said("/gqsync minimap"), "/gqsync minimap hides it")
db = a.env.GroupQuestSyncDB
a = newPlayer("Crousty", { quests = {}, db = db })
party(a)
check(not a.minimap().shown, "it stays hidden after a reload")
a.slash("minimap")
check(a.minimap().shown, "until shown again")

-- Translations --------------------------------------------------------------

-- Every language has the same texts as English, with the same %s and %d
local function loadLocale(locale)
	local ns = {}
	local env = setmetatable({ GetLocale = function() return locale end }, { __index = _G })
	setfenv(assert(loadfile("Locales/enUS.lua")), env)("GroupQuestSync", ns)
	local english = {}
	for key, value in pairs(ns.L) do english[key] = value end
	if locale ~= "enUS" then setfenv(assert(loadfile("Locales/" .. locale .. ".lua")), env)("GroupQuestSync", ns) end
	return ns.L, english
end
local function placeholders(text)
	local list = {}
	for found in text:gmatch("%%[sd]") do list[#list + 1] = found end
	return table.concat(list)
end
local locales = {}
for line in io.lines("GroupQuestSync.toc") do
	local locale = line:match("^Locales\\(%a%a%u%u)%.lua%s*$")
	if locale then locales[#locales + 1] = locale end
end
check(locales[1] == "enUS" and #locales >= 2, "English is loaded first, then the others")
for _, locale in ipairs(locales) do
	local translated, english = loadLocale(locale)
	for key, text in pairs(english) do
		local other = translated[key]
		check(locale == "enUS" or other ~= text or key:find("^CMD_"),
			locale .. " translates " .. key)
		check(type(other) == "string" and placeholders(other) == placeholders(text), locale .. " keeps the %s of " .. key)
	end
	for key in pairs(translated) do check(english[key], locale .. " has no unknown text " .. key) end
	local names = {}
	for key, text in pairs(translated) do
		if key:find("^CMD_") then
			check(text == text:lower() and not text:find("%s"), locale .. " command " .. key .. " is one lowercase word")
			check(not names[text], locale .. " command " .. text .. " is used once")
			names[text] = true
		end
	end
end
-- Every text the code uses exists
for _, path in ipairs({ "Core/Init.lua", "Core/Comm.lua", "Core/Sync.lua", "Core/Panel.lua", "Core/Minimap.lua", "Core/Commands.lua" }) do
	local code = assert(io.open(path)):read("*a")
	for key in code:gmatch("L%.([%u_]+)") do
		check(loadLocale("enUS")[key], path .. " uses a text that exists: " .. key)
	end
end

io.write(("%d checks, %d failures\n"):format(checks, failures))
if failures > 0 then error("tests failed", 0) end
