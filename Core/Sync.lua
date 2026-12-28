-- Compares my quest log with the party's, and decides when to raise the alert.
local _, ns = ...

local Sync = {}
ns.Sync = Sync

local CHECK_SECONDS = 5   -- between two looks at the quest log
local ASK_SECONDS = 15    -- between two questions to the others
local GRACE_SECONDS = 15  -- leave everyone time to accept the quest too

local since = {}    -- [GUID:quest] = when it was first seen missing
local alerted = {}  -- [GUID:quest] = true once the alert was raised for it
local lastAsk, lastHello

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
			members[#members + 1] = { unit = unit, guid = guid, name = ns.readable((UnitName(unit))) or "?" }
		end
	end
	return members
end

-- "on", "done", "missing", or nil when there is no way to know
local function getState(member, questID)
	if C_QuestLog.IsUnitOnQuest(member.unit, questID) then return "on" end
	local answer = ns.Comm:GetAnswer(member.guid, questID)
	if answer == "Q" then return "on" end
	if answer == "D" then return "done" end
	if answer == "N" then return "missing" end
	-- No answer: trust the game, unless the player is too far for it to know
	if UnitIsVisible(member.unit) then return "missing" end
end

--- Look for differences, refresh the panel and raise the alert if there is news.
function Sync:Check()
	local now = GetTime()
	local members = self:GetMembers()
	local entries, unsure = {}, {}
	local newSince, newAlerted, news = {}, {}, false
	local inCombat = InCombatLockdown()

	for _, quest in ipairs(#members > 0 and self:GetQuests() or {}) do
		if not ns.db.ignored[quest.id] then
			local entry = { id = quest.id, title = quest.title, missing = {}, done = {} }
			local ask = false
			for _, member in ipairs(members) do
				local key = member.guid .. ":" .. quest.id
				local state = getState(member, quest.id)
				if not C_QuestLog.IsUnitOnQuest(member.unit, quest.id) then ask = true end
				if state == "done" then
					entry.done[#entry.done + 1] = member.name
				elseif state == "missing" then
					newSince[key] = since[key] or now
					newAlerted[key] = alerted[key]
					if now - newSince[key] >= GRACE_SECONDS then
						entry.missing[#entry.missing + 1] = member.name
						if not alerted[key] and not inCombat then
							newAlerted[key], news = true, true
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
	events:SetScript("OnEvent", function(_, event, name)
		if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
			-- Say hello, to learn who has the addon. These events come in bursts.
			if not lastHello or GetTime() - lastHello >= 5 then
				lastHello = GetTime()
				ns.Comm:Ask({})
			end
		elseif name == ns.ADDON then
			ns:Print("le jeu a refusé l'action. Partagez la quête depuis le journal.")
		end
	end)
	C_Timer.NewTicker(CHECK_SECONDS, function() Sync:Check() end)
end
