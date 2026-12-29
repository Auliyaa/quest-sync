local ADDON, ns = ...

ns.ADDON = ADDON
ns.TITLE = "Group Quest Sync"

-- Helpers ---------------------------------------------------------------------

function ns:Print(message)
	print("|cff80c0ff" .. self.L.PRINT:format(self.TITLE, message))
end

--- The game may hide some facts behind "secret" values, which raise an error when
-- an addon looks at them. Treat those as unknown.
function ns.readable(value)
	if issecretvalue(value) then return nil end
	return value
end

--- The whole name of a player. In WoW: Forever it has two parts, "First Last", but
-- some of the game's functions may give only the first one. Take the first answer
-- with both parts, without the realm the game may add after a "-".
function ns.UnitFullName(unit)
	local name, realm = UnitName(unit)
	name, realm = ns.readable(name), ns.readable(realm)
	if type(name) ~= "string" or name == "" then return nil end
	if name:find(" ") then return name end
	local suffix = type(realm) == "string" and realm ~= "" and "-" .. realm
	for _, get in ipairs({
		function() return GetUnitName(unit, true) end,
		function() return UnitFullName(unit) end,
	}) do
		local ok, other = pcall(get) -- these may not exist, or refuse some units
		other = ok and ns.readable(other)
		if type(other) == "string" then
			if suffix and other:sub(-#suffix) == suffix then other = other:sub(1, -#suffix - 1) end
			if other:find(" ") then return other end
		end
	end
	return name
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

	GroupQuestSyncDB = GroupQuestSyncDB or {}
	ns.db = GroupQuestSyncDB
	ns.db.ignored = ns.db.ignored or {} -- [quest id] = true
	if ns.db.sound == nil then ns.db.sound = true end
	if ns.db.remember == nil then ns.db.remember = true end
	ns.db.alerted = ns.db.alerted or {} -- [GUID:quest id] = true, the alerts already raised
	ns.db.minimap = ns.db.minimap or {} -- angle =, hidden =

	ns.Comm:Init()
	ns.Panel:Init()
	ns.Sync:Init()
	ns.Minimap:Init()
end)
