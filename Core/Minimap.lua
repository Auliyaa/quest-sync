-- A button on the edge of the minimap: left-click checks now, right-click opens or
-- closes the window, and it can be dragged around the minimap.
local _, ns = ...
local L = ns.L

local MinimapButton = {}
ns.Minimap = MinimapButton

local DEFAULT_ANGLE = 225 -- degrees, bottom left

local button

local function place()
	local angle = math.rad(ns.db.minimap.angle or DEFAULT_ANGLE)
	local radius = Minimap:GetWidth() / 2 + 5
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function followCursor()
	local centerX, centerY = Minimap:GetCenter()
	local x, y = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	ns.db.minimap.angle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX))
	place()
end

local function showTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText(ns.TITLE)
	GameTooltip:AddLine(L.MINIMAP_LEFT, 1, 1, 1)
	GameTooltip:AddLine(L.MINIMAP_RIGHT, 1, 1, 1)
	GameTooltip:AddLine(L.MINIMAP_DRAG, 1, 1, 1)
	GameTooltip:Show()
end

function MinimapButton:Toggle()
	ns.db.minimap.hidden = not ns.db.minimap.hidden
	button:SetShown(not ns.db.minimap.hidden)
	ns:Print(ns.db.minimap.hidden and L.MINIMAP_HIDDEN:format(L.CMD_MINIMAP) or L.MINIMAP_SHOWN)
end

function MinimapButton:Init()
	button = CreateFrame("Button", "GroupQuestSyncMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local background = button:CreateTexture(nil, "BACKGROUND")
	background:SetSize(20, 20)
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetPoint("TOPLEFT", 7, -5)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(17, 17)
	icon:SetTexture("Interface\\AddOns\\" .. ns.ADDON .. "\\Media\\icon")
	icon:SetPoint("TOPLEFT", 7, -6)
	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetPoint("TOPLEFT")

	button:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "RightButton" then
			ns.Panel:Toggle()
		else
			ns.Panel:Open()
		end
	end)
	button:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		self:SetScript("OnUpdate", followCursor)
	end)
	button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	button:SetScript("OnEnter", showTooltip)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)

	place()
	button:SetShown(not ns.db.minimap.hidden)
end
