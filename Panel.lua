-- The panel on the left of the barber shop screen: saved looks for this race, an HD and a Non-HD tab, and a
-- box to save the one on screen. Picking a tab switches the game's High-Definition Models setting.
-- Point at a look to see it, click to choose it.

local _, ns = ...

local WIDTH, HEIGHT = 340, 400
local ROW_WIDTH, ROW_HEIGHT = 278, 24
-- Wait this long before showing a look or putting yours back, so sweeping over the list doesn't load each one.
local HOVER_SECONDS = 0.15
local MAX_NAME = 40

local panel
local rows = {}
local race, hd -- whose looks are listed, and for which models
local tabs = {}
local asking, mode -- the look being renamed or deleted, and which: "rename" or "delete"
local hovered, hoverCount = nil, 0

local draw

local function hover(look)
	hovered = look
	hoverCount = hoverCount + 1
	local count = hoverCount
	C_Timer.After(HOVER_SECONDS, function()
		if count ~= hoverCount then
			return
		end
		if hovered then
			ns.Preview(hovered)
		else
			ns.EndPreview()
		end
	end)
end

local function stopHover()
	hovered = nil
	hoverCount = hoverCount + 1
end

local function ask(look, what)
	asking, mode = look, what
	draw()
end

local function confirm(row)
	if mode == "rename" then
		if not ns.Rename(row.look, row.edit:GetText()) then
			return
		end
	else
		-- It may be on show: put the player's own look back.
		stopHover()
		ns.EndPreview()
		ns.Delete(row.look)
	end
	ask(nil)
end

local function textButton(row)
	local button = CreateFrame("Button", nil, row)
	button:SetSize(50, ROW_HEIGHT)
	button:SetNormalFontObject("GameFontNormalSmall")
	button:SetHighlightFontObject("GameFontHighlightSmall")
	-- Still pointing at the row.
	button:SetScript("OnEnter", function() hover(row.look) end)
	button:SetScript("OnLeave", function() hover(nil) end)
	return button
end

local function getRow(i)
	local row = rows[i]
	if row then
		return row
	end
	row = CreateFrame("Button", nil, panel.child)
	row:SetSize(ROW_WIDTH, ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
	row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

	row.second = textButton(row)
	row.second:SetPoint("RIGHT")
	row.first = textButton(row)
	row.first:SetPoint("RIGHT", row.second, "LEFT")

	row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.text:SetPoint("LEFT", 6, 0)
	row.text:SetPoint("RIGHT", row.first, "LEFT", -4, 0)
	row.text:SetJustifyH("LEFT")
	row.text:SetWordWrap(false)

	row.edit = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
	row.edit:SetPoint("LEFT", 10, 0)
	row.edit:SetPoint("RIGHT", row.first, "LEFT", -4, 0)
	row.edit:SetHeight(20)
	row.edit:SetAutoFocus(false)
	row.edit:SetMaxLetters(MAX_NAME)
	row.edit:SetScript("OnEnterPressed", function() confirm(row) end)
	row.edit:SetScript("OnEscapePressed", function() ask(nil) end)

	row:SetScript("OnEnter", function() hover(row.look) end)
	row:SetScript("OnLeave", function() hover(nil) end)
	row:SetScript("OnClick", function()
		if asking ~= row.look then
			stopHover()
			ns.Choose(row.look)
		end
	end)
	row.first:SetScript("OnClick", function()
		if asking == row.look then
			confirm(row)
		else
			ask(row.look, "rename")
		end
	end)
	row.second:SetScript("OnClick", function()
		if asking == row.look then
			ask(nil)
		else
			ask(row.look, "delete")
		end
	end)
	rows[i] = row
	return row
end

function draw()
	for _, tab in ipairs(tabs) do
		local open = tab.hd == hd
		tab:SetNormalFontObject(open and "GameFontHighlight" or "GameFontNormal")
		tab.line:SetShown(open)
	end
	local looks = race and ns.LooksFor(race, hd) or {}
	for i, look in ipairs(looks) do
		local row = getRow(i)
		row.look = look
		local renaming = asking == look and mode == "rename"
		local deleting = asking == look and mode == "delete"
		row.text:SetText(deleting and "Delete " .. look.name .. "?" or look.name)
		row.text:SetShown(not renaming)
		row.first:SetText(renaming and "Save" or deleting and "Yes" or "Rename")
		row.second:SetText(renaming and "Cancel" or deleting and "No" or "Delete")
		row.edit:SetShown(renaming)
		if renaming then
			row.edit:SetText(look.name)
			row.edit:SetFocus()
			row.edit:HighlightText()
		else
			row.edit:ClearFocus()
		end
		row:Show()
	end
	for i = #looks + 1, #rows do
		rows[i]:Hide()
	end
	panel.child:SetHeight(math.max(1, #looks * ROW_HEIGHT))
end

local function save()
	if ns.Save(panel.name:GetText()) then
		panel.name:SetText("")
		panel.name:ClearFocus()
		draw()
	end
end

-- Shown when the character itself is on screen, not a druid form or the like: Blizzard shows the body type buttons
-- at just those times.
local function update()
	panel:SetShown(BarberShopFrame.BodyTypes:IsShown())
	local nowRace, nowHD = ns.Race(), ns.IsHD()
	if nowHD ~= hd then
		stopHover()
		ns.ModeChanged()
		asking, mode = nil, nil
	end
	if nowRace ~= race or nowHD ~= hd then
		race, hd = nowRace, nowHD
		draw()
	end
end

local function addTab(text, isHD, x)
	local tab = CreateFrame("Button", nil, panel)
	tab:SetSize(100, 22)
	tab:SetPoint("TOP", x, -44)
	tab:SetNormalFontObject("GameFontNormal")
	tab:SetHighlightFontObject("GameFontHighlight")
	tab:SetText(text)
	tab.hd = isHD
	tab.line = tab:CreateTexture(nil, "ARTWORK")
	tab.line:SetColorTexture(1, 0.82, 0)
	tab.line:SetHeight(2)
	tab.line:SetPoint("BOTTOMLEFT", 10, 0)
	tab.line:SetPoint("BOTTOMRIGHT", -10, 0)
	tab:SetScript("OnClick", function()
		if ns.IsHD() ~= isHD then
			-- Blizzard's own checkbox does the switching, so the two always agree.
			BarberShopFrame.SDToggleButton:Click()
		end
	end)
	tab:SetShown(C_GameRules.IsSDHDToggleEnabled())
	tabs[#tabs + 1] = tab
end

function ns.BuildPanel()
	panel = CreateFrame("Frame", nil, BarberShopFrame)
	ns.panel = panel
	panel:Hide()
	panel:SetSize(WIDTH, HEIGHT)
	panel:SetPoint("TOPLEFT", 40, -130)
	panel:SetFrameStrata("HIGH")
	panel:EnableMouse(true)
	panel:EnableMouseWheel(true) -- or the wheel would zoom the character
	panel:SetScript("OnMouseWheel", function() end)

	-- The frame Blizzard's own options sit in on this screen.
	local backdrop = panel:CreateTexture(nil, "BACKGROUND")
	backdrop:SetAtlas("heavybronze-frame-background")
	backdrop:SetPoint("TOPLEFT", 10, -10)
	backdrop:SetPoint("BOTTOMRIGHT", -10, 10)
	local border = panel:CreateTexture(nil, "BORDER")
	border:SetAtlas("heavybronze-frame-basic")
	border:SetAllPoints()

	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -22)
	title:SetText("Saved Looks")

	addTab("HD", true, -55)
	addTab("Non-HD", false, 55)

	local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
	scroll.scrollBarHideable = true
	scroll:SetPoint("TOPLEFT", 20, -74)
	scroll:SetPoint("BOTTOMRIGHT", -42, 60)
	panel.child = CreateFrame("Frame", nil, scroll)
	panel.child:SetSize(ROW_WIDTH, 1)
	scroll:SetScrollChild(panel.child)

	local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	button:SetSize(70, 24)
	button:SetPoint("BOTTOMRIGHT", -22, 24)
	button:SetText("Save")
	button:SetScript("OnClick", save)
	button:Disable()

	panel.name = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
	panel.name:SetHeight(20)
	panel.name:SetPoint("LEFT", panel, "BOTTOMLEFT", 30, 36)
	panel.name:SetPoint("RIGHT", button, "LEFT", -8, 0)
	panel.name:SetAutoFocus(false)
	panel.name:SetMaxLetters(MAX_NAME)
	panel.name:SetScript("OnEnterPressed", save)
	panel.name:SetScript("OnEscapePressed", panel.name.ClearFocus)
	panel.name:SetScript("OnTextChanged", function(self)
		button:SetEnabled(strtrim(self:GetText()) ~= "")
	end)

	panel:SetScript("OnShow", function()
		race, hd = ns.Race(), ns.IsHD()
		draw()
	end)
	panel:SetScript("OnHide", function()
		stopHover()
		ns.Forget()
		asking, mode = nil, nil
	end)

	for _, method in ipairs({ "UpdateSex", "SetViewingShapeshiftForm", "SetViewingChrModel",
		"UpdateCharCustomizationFrame" }) do
		hooksecurefunc(BarberShopFrame, method, update)
	end
	-- The player's own changes win over a look still being put on.
	for _, method in ipairs({ "SetCustomizationChoice", "SetCharacterSex", "Reset", "RandomizeAppearance" }) do
		hooksecurefunc(BarberShopFrame, method, ns.Forget)
	end
	if BarberShopFrame:IsShown() then
		update()
	end
end
