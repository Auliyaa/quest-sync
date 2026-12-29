-- Talks with the Group Quest Sync of the other party members, over hidden messages.
--
-- The game itself can tell whether a party member is on a quest, but not whether
-- they already turned it in, and it may not know when they are far away. So we ask:
--   ?<my GUID>;123,456     who has these quests?
--   !<my GUID>;Q123,D456   Q: I am on it, D: I have done it, N: neither
local _, ns = ...

local Comm = {}
ns.Comm = Comm

local PREFIX = "GroupQuestSync"
local MAX_IDS = 25    -- per message, which can't be longer than 255 letters
local FRESH = 40      -- seconds an answer is trusted; questions are repeated before that

local peers = {}      -- [GUID] = { [quest id] = { state =, at = } }

local function send(kind, list)
	local guid = ns.readable(UnitGUID("player"))
	if not guid or not ns:InParty() or C_ChatInfo.InChatMessagingLockdown() then return end
	-- An empty list still says "I am here"
	for first = 1, math.max(#list, 1), MAX_IDS do
		local last = math.min(first + MAX_IDS - 1, #list)
		C_ChatInfo.SendAddonMessage(PREFIX, kind .. guid .. ";" .. table.concat(list, ",", first, last), "PARTY")
	end
end

function Comm:Ask(questIDs)
	send("?", questIDs)
end

local function answer(body)
	local list = {}
	for text in body:gmatch("%d+") do
		local id = tonumber(text)
		local state = C_QuestLog.IsOnQuest(id) and "Q"
			or C_QuestLog.IsQuestFlaggedCompleted(id) and "D" or "N"
		list[#list + 1] = state .. id
	end
	send("!", list)
end

local function onMessage(text)
	local kind, guid, body = text:match("^([?!])([^;]+);(.*)$")
	if not kind or guid == ns.readable(UnitGUID("player")) then return end
	peers[guid] = peers[guid] or {}
	if kind == "?" then
		answer(body)
	else
		for state, id in body:gmatch("([QDN])(%d+)") do
			peers[guid][tonumber(id)] = { state = state, at = GetTime() }
		end
		ns.Sync:Check()
	end
end

--- What this player last said about a quest: "Q", "D", "N", or nil if unknown.
function Comm:GetAnswer(guid, questID)
	local said = peers[guid] and peers[guid][questID]
	if said and GetTime() - said.at <= FRESH then return said.state end
end

--- Has this player been heard, so do they have the addon?
function Comm:HasAddon(guid)
	return peers[guid] ~= nil
end

function Comm:Init()
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	local events = CreateFrame("Frame")
	events:RegisterEvent("CHAT_MSG_ADDON")
	events:RegisterEvent("QUEST_TURNED_IN")
	events:SetScript("OnEvent", function(_, event, first, text)
		if event == "QUEST_TURNED_IN" then
			send("!", { "D" .. first }) -- before the others notice it is gone
		elseif ns.readable(first) == PREFIX and ns.readable(text) then
			onMessage(text)
		end
	end)
end
