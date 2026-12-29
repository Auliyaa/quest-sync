-- Compares my quest log with the party's, and decides when to raise the alert.
local _, ns = ...

local Sync = {}
ns.Sync = Sync

local CHECK_SECONDS = 5   -- between two looks at the quest log
local ASK_SECONDS = 15    -- between two questions to the others
local GRACE_SECONDS = 15  -- leave everyone time to accept the quest too
local SCAN_SECONDS = 3    -- between two checks by hand, to stay under the game's message limit

local since = {}    -- [GUID:quest] = when it was first seen missing
local alerted = {}  -- [GUID:quest] = true once the alert was raised for it
local seenOn = {}   -- [GUID:quest] = true once the game said they have the quest
local lastAsk, lastHello, lastScan

--- My quests, without headers and the hidden ones the game uses internally.
function Sync:GetQuests()
	local quests = {}
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and not (info.isHeader or info.isHidden or info.isTask or info.isBounty or info.isInternalOnly) then
			quests[#quests + 1] = { id = info.questID, title = info.title }
		end
	end
	return quests
end

--- The party members who are online: { { unit =, guid =, name = }, ... }.
function Sync:GetMembers()
	local members = {}
	if not ns:InParty() then return members end
	for i = 1, GetNumSubgroupMembers() do
		local unit = "party" .. i
		local guid = ns.readable(UnitGUID(unit))
		if guid and UnitIsConnected(unit) then
			members[#members + 1] = { unit = unit, guid = guid, name = ns.UnitFullName(unit) or "?" }
		end
	end
	return members
end

-- "on", "done", "missing", or nil when there is no way to know
local function getState(member, questID, key)
	if C_QuestLog.IsUnitOnQuest(member.unit, questID) then
		seenOn[key] = true
		return "on"
	end
	local answer = ns.Comm:GetAnswer(member.guid, questID)
	if answer == "Q" then return "on" end
	if answer == "D" then return "done" end
	if answer == "N" then return "missing" end
	-- No answer: trust the game, unless the player is too far for it to know. When
	-- they come closer, it may see them before it knows their quests: so if it has
	-- already seen them with the quest, it doesn't know better now.
	if UnitIsVisible(member.unit) and not seenOn[key] then return "missing" end
end

--- Look for differences, refresh the panel and raise the alert if there is news.
function Sync:Check()
	local now = GetTime()
	local members = self:GetMembers()
	local entries, unsure = {}, {}
	local newSince, newAlerted, news = {}, {}, false
	local inCombat = InCombatLockdown()
	local memory = ns.db.remember and ns.db.alerted -- alerts kept across sessions

	for _, quest in ipairs(#members > 0 and self:GetQuests() or {}) do
		if not ns.db.ignored[quest.id] then
			local entry = { id = quest.id, title = quest.title, missing = {}, done = {} }
			local ask = false
			for _, member in ipairs(members) do
				local key = member.guid .. ":" .. quest.id
				local state = getState(member, quest.id, key)
				if not C_QuestLog.IsUnitOnQuest(member.unit, quest.id) then ask = true end
				if state == "done" then
					entry.done[#entry.done + 1] = member.name
				elseif state == "missing" then
					newSince[key] = since[key] or now
					newAlerted[key] = alerted[key]
					if now - newSince[key] >= GRACE_SECONDS then
						entry.missing[#entry.missing + 1] = member.name
						if memory and memory[key] then
							newAlerted[key] = true -- already told, once is enough
						elseif not alerted[key] and not inCombat then
							newAlerted[key], news = true, true
							if memory then memory[key] = true end
						end
					end
				elseif not state then -- keep what we knew
					newSince[key], newAlerted[key] = since[key], alerted[key]
				end
			end
			if ask then unsure[#unsure + 1] = quest.id end
			if #entry.missing > 0 or #entry.done > 0 then
				entry.pushable = #entry.missing > 0 and C_QuestLog.IsPushableQuest(quest.id)
				entries[#entries + 1] = entry
			end
		end
	end
	since, alerted = newSince, newAlerted

	-- What can be acted upon first
	local sorted = {}
	for _, wanted in ipairs({ true, false }) do
		for _, entry in ipairs(entries) do
			if (#entry.missing > 0) == wanted then sorted[#sorted + 1] = entry end
		end
	end
	self.entries, self.members = sorted, members

	if #unsure > 0 and (not lastAsk or now - lastAsk >= ASK_SECONDS) then
		lastAsk = now
		ns.Comm:Ask(unsure)
	end

	ns.Panel:Update()
	if news then ns.Panel:Alert() end
end

--- Ask everyone about all my quests now, instead of waiting for the next round.
function Sync:Scan()
	local now = GetTime()
	if not lastScan or now - lastScan >= SCAN_SECONDS then
		local ids = {}
		for _, quest in ipairs(ns:InParty() and self:GetQuests() or {}) do ids[#ids + 1] = quest.id end
		lastScan, lastAsk = now, now
		ns.Comm:Ask(ids)
	end
	self:Check()
end

--- Alert only once per player and quest, and remember it after a reload.
function Sync:SetRemember(on)
	ns.db.remember = on
	if not on then ns.db.alerted = {} end
end

--- The quest left my log: if I take it again, the others will be worth an alert.
local function forgetQuest(questID)
	local suffix = ":" .. tostring(questID)
	for key in pairs(ns.db.alerted) do
		if key:sub(-#suffix) == suffix then ns.db.alerted[key] = nil end
	end
end

--- Share a quest with the party, as the button of the quest log does.
function Sync:Share(questID)
	local index = C_QuestLog.GetLogIndexForQuestID(questID)
	if index then QuestLogPushQuest(index) end
end

function Sync:Ignore(questID)
	ns.db.ignored[questID] = true
	self:Check()
end

function Sync:ForgetIgnored()
	ns.db.ignored = {}
	self:Check()
end

function Sync:Init()
	self.entries, self.members = {}, {}
	local events = CreateFrame("Frame")
	events:RegisterEvent("GROUP_ROSTER_UPDATE")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:RegisterEvent("ADDON_ACTION_BLOCKED")
	events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
	events:RegisterEvent("QUEST_TURNED_IN")
	pcall(events.RegisterEvent, events, "QUEST_REMOVED") -- in case this game doesn't have it
	events:SetScript("OnEvent", function(_, event, name)
		if event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then
			if ns.readable(name) then forgetQuest(name) end
		elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
			-- Say hello, to learn who has the addon. These events come in bursts.
			if not lastHello or GetTime() - lastHello >= 5 then
				lastHello = GetTime()
				ns.Comm:Ask({})
			end
		elseif name == ns.ADDON then
			ns:Print(ns.L.BLOCKED)
		end
	end)
	C_Timer.NewTicker(CHECK_SECONDS, function() Sync:Check() end)
end
