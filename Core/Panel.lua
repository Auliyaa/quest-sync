-- The window that lists the differences. It opens by itself for the alert.
local _, ns = ...
local L = ns.L

local Panel = {}
ns.Panel = Panel

local WIDTH = 400       -- names have two words in WoW: Forever
local ROW_HEIGHT = 36
local MAX_ROWS = 8
local TOP = 34           -- room for the title
local SENT_SECONDS = 5   -- how long a share button stays off after a click

local frame
local rows = {}
local sentAt = {}        -- [quest id] = when it was last shared
local openedByAlert = false

local function savePosition(self)
	self:StopMovingOrSizing()
	local point, _, relativePoint, x, y = self:GetPoint()
	ns.db.position = { point, relativePoint, x, y }
end

local function restorePosition()
	local position = ns.db.position or { "TOP", "TOP", 0, -160 }
	frame:ClearAllPoints()
	frame:SetPoint(position[1], UIParent, position[2], position[3], position[4])
end

local function newText(parent, font, width)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	text:SetWidth(width)
	text:SetJustifyH("LEFT")
	text:SetWordWrap(false)
	return text
end

local function createRow(index)
	local row = CreateFrame("Frame", nil, frame)
	row:SetSize(WIDTH - 24, ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 12, -TOP - (index - 1) * ROW_HEIGHT)

	row.title = newText(row, "GameFontNormal", WIDTH - 150)
	row.title:SetPoint("TOPLEFT", 0, -3)
	row.who = newText(row, "GameFontHighlightSmall", WIDTH - 150)
	row.who:SetPoint("TOPLEFT", 0, -19)

	row.ignore = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
	row.ignore:SetSize(20, 20)
	row.ignore:SetPoint("RIGHT")
	row.ignore:SetScript("OnClick", function()
		ns:Print(L.IGNORED:format(row.entry.title, L.CMD_IGNORED))
		ns.Sync:Ignore(row.entry.id)
	end)
	row.ignore:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L.IGNORE_TOOLTIP)
		GameTooltip:Show()
	end)
	row.ignore:SetScript("OnLeave", function() GameTooltip:Hide() end)

	row.share = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
	row.share:SetSize(84, 22)
	row.share:SetPoint("RIGHT", row.ignore, "LEFT", -4, 0)
	row.share:SetScript("OnClick", function()
		sentAt[row.entry.id] = GetTime()
		ns.Sync:Share(row.entry.id)
		Panel:Update()
	end)

	row.note = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	row.note:SetPoint("RIGHT", row.ignore, "LEFT", -4, 0)
	return row
end

local function fillRow(row, entry)
	row.entry = entry
	row.title:SetText(entry.title)
	local who = {}
	if #entry.missing > 0 then who[1] = "|cffff6060" .. L.MISSING .. "|r " .. table.concat(entry.missing, ", ") end
	if #entry.done > 0 then who[#who + 1] = "|cff80ff80" .. L.DONE .. "|r " .. table.concat(entry.done, ", ") end
	row.who:SetText(table.concat(who, "  "))

	local sent = sentAt[entry.id] and GetTime() - sentAt[entry.id] < SENT_SECONDS
	row.share:SetShown(entry.pushable)
	row.share:SetEnabled(not sent)
	row.share:SetText(sent and L.SENT or L.SHARE)
	row.note:SetText(#entry.missing > 0 and not entry.pushable and L.NOT_PUSHABLE or "")
	row:Show()
end

local function getFooter(hidden)
	if not ns:InParty() then return L.NOT_IN_PARTY end
	if hidden > 0 then return L.MORE:format(hidden) end
	local without = {}
	for _, member in ipairs(ns.Sync.members) do
		if not ns.Comm:HasAddon(member.guid) then without[#without + 1] = member.name end
	end
	if #without > 0 then return L.NO_ADDON .. table.concat(without, ", ") end
	return #ns.Sync.entries == 0 and L.IN_SYNC or ""
end

function Panel:Update()
	local entries = ns.Sync.entries
	if openedByAlert and (not entries[1] or #entries[1].missing == 0) then
		frame:Hide() -- everything is settled
	end
	if not frame:IsShown() then return end
	frame.remember:SetChecked(ns.db.remember)
	local count = math.min(#entries, MAX_ROWS)
	for i = 1, count do
		rows[i] = rows[i] or createRow(i)
		fillRow(rows[i], entries[i])
	end
	for i = count + 1, #rows do rows[i]:Hide() end

	local footer = getFooter(#entries - count)
	frame.footer:SetText(footer)
	frame:SetHeight(TOP + count * ROW_HEIGHT + (footer ~= "" and 26 or 10))
end

--- Someone is missing a quest: open the window, with a sound.
function Panel:Alert()
	if not frame:IsShown() then
		frame:Show()
		openedByAlert = true
	end
	self:Update()
	if ns.db.sound then PlaySound(SOUNDKIT.IG_PLAYER_INVITE) end
end

--- Open the window by hand, and check right away.
function Panel:Open()
	frame:Show()
	openedByAlert = false
	ns.Sync:Scan()
end

function Panel:Toggle()
	if frame:IsShown() then
		frame:Hide()
	else
		self:Open()
	end
end

function Panel:ResetPosition()
	ns.db.position = nil
	restorePosition()
end

function Panel:Init()
	frame = CreateFrame("Frame", "GroupQuestSyncPanel", UIParent, "TooltipBackdropTemplate")
	frame:Hide()
	frame:SetSize(WIDTH, 60)
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", savePosition)
	frame:SetScript("OnHide", function() openedByAlert = false end)

	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 12, -10)
	title:SetText(ns.TITLE)

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
	close:SetPoint("TOPRIGHT", -4, -4)
	close:SetScript("OnClick", function() frame:Hide() end)

	local remember = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
	remember:SetSize(24, 24)
	remember:SetPoint("RIGHT", close, "LEFT", -4, 0)
	remember:SetScript("OnClick", function(self)
		ns.Sync:SetRemember(self:GetChecked() and true or false)
	end)
	remember:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L.REMEMBER)
		GameTooltip:AddLine(L.REMEMBER_TOOLTIP, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	remember:SetScript("OnLeave", function() GameTooltip:Hide() end)
	local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("RIGHT", remember, "LEFT", 0, 1)
	label:SetText(L.REMEMBER)
	frame.remember = remember

	frame.footer = newText(frame, "GameFontDisableSmall", WIDTH - 24)
	frame.footer:SetPoint("BOTTOMLEFT", 12, 10)
	restorePosition()
end
