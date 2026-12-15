-- Runs Looks.lua and Panel.lua against a mocked barber shop: save, preview, put back, choose, the other body type with
-- its late option reset, forced changes and unavailable choices. Usage: lua dev/looks_check.lua (from the addon folder).
local fails = 0
local function check(cond, msg)
	if not cond then fails = fails + 1; print("FAIL: " .. msg) end
end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

local Widget = {}
Widget.__index = function(_, k) return Widget[k] or (k:match("^[A-Z]") and function() end) or nil end
local created = {}
local function widget() return setmetatable({ shown = true, scripts = {} }, Widget) end
function Widget:SetScript(n, f) self.scripts[n] = f end
function Widget:SetText(t) self.value = t; if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function Widget:GetText() return self.value or "" end
function Widget:IsShown() return self.shown end
function Widget:SetShown(on)
	on = on and true or false
	if on == self.shown then return end
	self.shown = on
	local f = self.scripts[on and "OnShow" or "OnHide"]
	if f then f(self) end
end
function Widget:Show() self:SetShown(true) end
function Widget:Hide() self:SetShown(false) end
function Widget:CreateTexture() return widget() end
function Widget:CreateFontString() return widget() end
function CreateFrame() local w = widget(); created[#created + 1] = w; return w end
function hooksecurefunc(t, k, f) local o = t[k]; t[k] = function(...) local r = o(...); f(...); return r end end
local clock, timers = 0, {}
C_Timer = { After = function(s, f) timers[#timers + 1] = { at = clock + s, f = f } end }
local function wait(s)
	local stop = clock + s
	while true do
		local best
		for i, t in ipairs(timers) do if t.at <= stop and (not best or t.at < timers[best].at) then best = i end end
		if not best then break end
		local t = table.remove(timers, best)
		clock = t.at
		t.f()
	end
	clock = stop
end

-- The shop: options 1-3 for sex 0, 11-13 for sex 1. Style 2 of the first forces the third back to 1.
local sd, sdChosen = false, {}
C_GameRules = { AccountHasSDEnabled = function() return sd end, IsSDHDToggleEnabled = function() return true end }
local sex, chosen, locked = 0, { [1] = 1, [2] = 1, [3] = 1, [11] = 1, [12] = 1, [13] = 1 }, {}
local events
local function force() events.scripts.OnEvent(events, "BARBER_SHOP_FORCE_CUSTOMIZATIONS_UPDATE") end
C_BarberShop = {
	GetCurrentCharacterData = function() return { fileName = "Troll", sex = sex } end,
	GetAvailableCustomizations = function()
		local options = {}
		if sd then
			local choices = {}
			for c = 1, 4 do choices[c] = { id = 50000 + c } end
			return { { options = { { id = 500, name = "Classic", choices = choices, currentChoiceIndex = sdChosen[500] or 1 } } } }
		end
		for n = 1, 3 do
			local id = sex * 10 + n
			local choices = {}
			for c = 1, 4 do choices[c] = { id = id * 100 + c, isLocked = locked[id * 100 + c], ineligibleChoice = true } end
			options[n] = { id = id, name = "Option " .. n, choices = choices, currentChoiceIndex = chosen[id] }
		end
		return { { options = options }, { chrModelID = 5, options = { { id = 99, name = "Form", choices = { { id = 1 } }, currentChoiceIndex = 1 } } } }
	end,
	SetCustomizationChoice = function(id, choice)
		if sd then sdChosen[id] = choice - 50000; return end
		chosen[id] = choice - id * 100
		if id % 10 == 1 and chosen[id] == 2 then chosen[id + 2] = 1 end
	end,
}
BarberShopFrame = widget()
BarberShopFrame.BodyTypes = widget()
for _, m in ipairs({ "UpdateSex", "SetViewingShapeshiftForm", "SetViewingChrModel", "UpdateCharCustomizationFrame", "Reset",
	"RandomizeAppearance" }) do BarberShopFrame[m] = function() end end
function BarberShopFrame:SetCustomizationChoice(id, choice) C_BarberShop.SetCustomizationChoice(id, choice) end
function BarberShopFrame:SetCharacterSex(s)
	sex = s
	C_Timer.After(0.5, function() for n = 1, 3 do chosen[s * 10 + n] = 1 end; force() end) -- the late reset
	self:UpdateSex()
end
BarberShopFrame.SDToggleButton = widget()
function BarberShopFrame.SDToggleButton:Click()
	sd = not sd
	BarberShopFrame:UpdateCharCustomizationFrame(true, true)
	C_Timer.After(0.5, function() sdChosen = {}; force() end) -- the late reset
end
local said = {}
UIErrorsFrame = { AddMessage = function(_, m) said[#said + 1] = m end }
local realPrint = print
local ns = {}
for _, f in ipairs({ "Looks.lua", "Panel.lua" }) do assert(loadfile(f))("Disorder_Barber", ns) end
events = created[1]
print = function() end
Disorder_BarberDB = { looks = { { name = "Old", race = "Orc", sex = 0, options = { {}, {}, {}, {}, {} } } } }
events.scripts.OnEvent(events, "ADDON_LOADED", "Disorder_Barber")
print = function(...) if tostring((...)):match("^FAIL") then realPrint(...) end end
BarberShopFrame:UpdateSex()

local function wear(s, a, b, c) sex = s; chosen[s * 10 + 1], chosen[s * 10 + 2], chosen[s * 10 + 3] = a, b, c end
local function wearing(s, a, b, c)
	return sex == s and chosen[s * 10 + 1] == a and chosen[s * 10 + 2] == b and chosen[s * 10 + 3] == c
end
local looks = Disorder_BarberDB.looks
check(looks[1].hd == false, "old look sorted"); table.remove(looks, 1)

wear(0, 2, 3, 1); check(ns.Save(" Red "), "save"); check(looks[1].name == "Red", "name trimmed")
check(#looks[1].options == 3, "forms left out")
check(not ns.Save("red"), "duplicate refused"); check(not ns.Save("  "), "empty refused")
wear(1, 4, 3, 2); ns.Save("Other")
wear(0, 3, 3, 3)

ns.Preview(looks[1]); check(wearing(0, 2, 3, 1), "preview on")
ns.EndPreview(); check(wearing(0, 3, 3, 3), "put back after a forced change")

ns.Preview(looks[2]); check(wearing(1, 4, 3, 2), "other body type on")
wait(1); check(wearing(1, 4, 3, 2), "kept through the late reset")
ns.Preview(looks[1]); ns.EndPreview(); wait(3); check(wearing(0, 3, 3, 3), "back after two previews")

ns.Preview(looks[2]); ns.EndPreview(); ns.Preview(looks[1]); ns.EndPreview(); wait(3)
check(wearing(0, 3, 3, 3), "back after quick previews")
ns.Preview(looks[2]); ns.Save("Mine"); ns.EndPreview(); wait(3)
check(looks[3].sex == 0 and looks[3].options[1].choice == 103, "saving during a preview saves the chosen look")

said = {}
ns.Choose(looks[2]); wait(3); check(wearing(1, 4, 3, 2), "chosen"); check(#said == 0, "nothing to report")
ns.EndPreview(); check(wearing(1, 4, 3, 2), "stays chosen")

-- The player changes something while a look settles: theirs wins.
ns.Choose(looks[1]); BarberShopFrame:SetCustomizationChoice(2, 204); wait(0.4)
check(chosen[2] == 4, "player's change kept")
wait(3)

wear(0, 1, 1, 1); locked[203] = true; said = {}
ns.Choose(looks[1]); check(wearing(0, 2, 1, 1), "locked choice skipped")
check(said[1] == "Couldn't set: Option 2", "locked choice reported")
locked = {}

-- Through the panel: rows are made in order after it's built.
local function row(name)
	for _, w in ipairs(created) do if w.look and w.look.name == name and w.shown and w.first then return w end end
end
ns.panel:Hide(); ns.panel:Show()
wear(0, 1, 1, 1)
local red = row("Red")
red.scripts.OnEnter(); wait(0.05); check(wearing(0, 1, 1, 1), "waits before showing"); wait(0.2)
check(wearing(0, 2, 3, 1), "hover shows"); red.scripts.OnLeave(); wait(0.2); check(wearing(0, 1, 1, 1), "leave puts back")
red.scripts.OnEnter(); wait(0.2); red.scripts.OnClick(); red.scripts.OnLeave(); wait(0.2)
check(wearing(0, 2, 3, 1), "click keeps")
red.first.scripts.OnClick(); red.edit:SetText("Other"); red.first.scripts.OnClick(); check(looks[1].name == "Red", "rename to a taken name refused")
red.edit:SetText("Crimson"); red.first.scripts.OnClick(); check(looks[1].name == "Crimson", "rename")
wear(0, 1, 1, 1)
red.second.scripts.OnEnter(); wait(0.2); red.second.scripts.OnClick(); check(#looks == 3, "delete asks first")
red.first.scripts.OnClick(); check(#looks == 2 and looks[1].name == "Other", "deleted")
check(wearing(0, 1, 1, 1), "deleting a previewed look puts yours back")

-- Tabs
wait(3)
local tabs = {}
for _, w in ipairs(created) do if w.line then tabs[w.value] = w end end
tabs["HD"].scripts.OnClick(); check(not sd, "the open tab does nothing")
check(row("Other") and tabs["HD"].line.shown, "HD looks listed")
tabs["Non-HD"].scripts.OnClick(); check(sd and tabs["Non-HD"].line.shown and not row("Other"), "Non-HD tab opens")
sdChosen[500] = 3; check(ns.Save("Other"), "same name allowed in the other tab")
check(looks[#looks].hd == false and #looks[#looks].options == 1, "saved as non-HD")
ns.panel:Hide(); ns.panel:Show(); sdChosen[500] = 1
ns.Choose(looks[#looks]); wait(3); check(sdChosen[500] == 3, "kept through the late reset after a switch")
BarberShopFrame.SDToggleButton:Click(); check(tabs["HD"].line.shown and row("Other").look.hd, "the checkbox moves the tab")

if fails == 0 then realPrint("looks OK") end
os.exit(fails == 0)
