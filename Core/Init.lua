local ADDON, ns = ...

ns.ADDON = ADDON
ns.TITLE = "Quest Sync"

-- Helpers ---------------------------------------------------------------------

function ns:Print(message)
	print("|cff80c0ff" .. self.TITLE .. " :|r " .. message)
end

--- The game may hide some facts behind "secret" values, which raise an error when
-- an addon looks at them. Treat those as unknown.
function ns.readable(value)
	if issecretvalue(value) then return nil end
	return value
end

--- Only a normal party is compared: not a raid, not a group made by the game.
function ns:InParty()
	return IsInGroup(LE_PARTY_CATEGORY_HOME) and not IsInRaid()
end

-- Startup ---------------------------------------------------------------------

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
	if name ~= ADDON then return end
	self:UnregisterEvent("ADDON_LOADED")

	QuestSyncDB = QuestSyncDB or {}
	ns.db = QuestSyncDB
	ns.db.ignored = ns.db.ignored or {} -- [quest id] = true
	if ns.db.sound == nil then ns.db.sound = true end

	ns.Comm:Init()
	ns.Panel:Init()
	ns.Sync:Init()
end)
