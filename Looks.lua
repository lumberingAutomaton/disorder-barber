-- Looks: reading the one on screen, saving it, and putting one on. A look is the body type and a choice for every
-- option. Nothing here is paid for or kept until the player clicks Blizzard's Accept.

local ADDON, ns = ...

-- After a body type change the model reloads and the options may be reset once it has; keep putting the look back on
-- for this long.
local SETTLE_SECONDS = 2
-- One choice can force others to change, so go over the options again until nothing moves, at most this often.
local MAX_PASSES = 5

local base -- while a look is being previewed: the look to put back
local target -- the look being put on: { look, force, report }
local busy -- we're the ones changing things
local modelChanges = 0 -- HD mode changes whose model is still loading

-- HD and non-HD models have separate options, with their own IDs, so a look only fits the mode it was saved in.
function ns.IsHD()
	return not C_GameRules.AccountHasSDEnabled()
end

-- Every option of the character itself, by ID. Druid forms, mounts and other models are left out.
local function readOptions()
	local options, order = {}, {}
	for _, category in ipairs(C_BarberShop.GetAvailableCustomizations() or {}) do
		if not category.chrModelID and not category.spellShapeshiftFormID then
			for _, option in ipairs(category.options) do
				if not options[option.id] then
					options[option.id] = option
					order[#order + 1] = option
				end
			end
		end
	end
	return options, order
end

local function currentChoice(option)
	local choice = option and option.currentChoiceIndex and option.choices[option.currentChoiceIndex]
	return choice and choice.id
end

local function readLook()
	local character = C_BarberShop.GetCurrentCharacterData()
	if not character then
		return nil
	end
	local look = { race = character.fileName, hd = ns.IsHD(), sex = character.sex, options = {} }
	local _, order = readOptions()
	for _, option in ipairs(order) do
		local choice = currentChoice(option)
		if choice then
			look.options[#look.options + 1] = { id = option.id, choice = choice, name = option.name }
		end
	end
	return look
end

local function canChoose(option, choiceID, force)
	for _, choice in ipairs(option.choices) do
		if choice.id == choiceID then
			return force or not choice.isLocked
		end
	end
	return false
end

local function setOptions(look, force)
	for _ = 1, MAX_PASSES do
		local changed = false
		for _, saved in ipairs(look.options) do
			local option = readOptions()[saved.id]
			if option and currentChoice(option) ~= saved.choice and canChoose(option, saved.choice, force) then
				C_BarberShop.SetCustomizationChoice(saved.id, saved.choice)
				changed = true
			end
		end
		if not changed then
			return
		end
	end
end

-- Names of what isn't on as saved.
local function missing(look)
	local names = {}
	local character = C_BarberShop.GetCurrentCharacterData()
	if not character or character.sex ~= look.sex then
		names[1] = "Body Type"
	end
	local options = readOptions()
	for _, saved in ipairs(look.options) do
		if currentChoice(options[saved.id]) ~= saved.choice then
			names[#names + 1] = saved.name
		end
	end
	return names
end

local function putOnTarget()
	local look = target.look
	local character = C_BarberShop.GetCurrentCharacterData()
	if not character then
		return false
	end
	busy = true
	local switched = character.sex ~= look.sex
	if switched then
		BarberShopFrame:SetCharacterSex(look.sex)
	end
	setOptions(look, target.force)
	-- Redraw Blizzard's options without moving the camera.
	BarberShopFrame:UpdateCharCustomizationFrame(false, true)
	busy = false
	return switched
end

local function finish()
	local done = target
	target = nil
	if done.report then
		local names = missing(done.look)
		if #names > 0 then
			ns.Say("Couldn't set: " .. table.concat(names, ", "), true)
		end
	end
end

local function putOn(look, force, report)
	-- A body type or HD mode change still settling may yet reset the options, so this look has to wait it out too.
	local settling = target ~= nil or modelChanges > 0
	local mine = { look = look, force = force, report = report }
	target = mine
	if putOnTarget() or settling then
		C_Timer.After(SETTLE_SECONDS, function()
			if target == mine then
				putOnTarget()
				finish()
			end
		end)
	else
		finish()
	end
end

-- The player changed something, or left: stop putting anything on or back.
function ns.Forget()
	if not busy then
		base, target = nil, nil
	end
end

-- HD mode was switched: whatever was being put on belongs to the other model.
function ns.ModeChanged()
	base, target = nil, nil
	modelChanges = modelChanges + 1
	C_Timer.After(SETTLE_SECONDS, function() modelChanges = modelChanges - 1 end)
end

-- Blizzard says the options changed under us, as after a body type change.
function ns.OptionsReset()
	if target and not busy then
		putOnTarget()
	end
end

-- The look that's really chosen, whatever is being previewed or still settling.
local function chosenLook()
	return base or (target and target.look) or readLook()
end

function ns.Preview(look)
	base = chosenLook()
	if base then
		putOn(look, false, false)
	end
end

function ns.EndPreview()
	if base then
		local look = base
		base = nil
		putOn(look, true, false)
	end
end

function ns.Choose(look)
	base = nil
	putOn(look, false, true)
end

-- The save

function ns.Race()
	local character = C_BarberShop.GetCurrentCharacterData()
	return character and character.fileName
end

function ns.LooksFor(race, hd)
	local looks = {}
	for _, look in ipairs(ns.db.looks) do
		if look.race == race and look.hd == hd then
			looks[#looks + 1] = look
		end
	end
	return looks
end

-- The name tidied up, or nil if it's empty or another look in the same list has it.
local function usableName(name, race, hd, except)
	name = strtrim(name)
	if name == "" then
		return nil
	end
	for _, look in ipairs(ns.LooksFor(race, hd)) do
		if look ~= except and look.name:lower() == name:lower() then
			ns.Say("You already have a look named " .. look.name .. ".")
			return nil
		end
	end
	return name
end

function ns.Save(name)
	local now = chosenLook()
	name = now and usableName(name, now.race, now.hd)
	if not name then
		return false
	end
	-- A copy: the look may be one that's already saved.
	local look = { name = name, race = now.race, hd = now.hd, sex = now.sex, options = {} }
	for i, option in ipairs(now.options) do
		look.options[i] = { id = option.id, choice = option.choice, name = option.name }
	end
	table.insert(ns.db.looks, look)
	return true
end

function ns.Rename(look, name)
	name = usableName(name, look.race, look.hd, look)
	if not name then
		return false
	end
	look.name = name
	return true
end

function ns.Delete(look)
	for i, other in ipairs(ns.db.looks) do
		if other == look then
			table.remove(ns.db.looks, i)
			return
		end
	end
end

-- The barber shop hides chat, so messages go to the error text at the top of its screen.
function ns.Say(message, chatToo)
	UIErrorsFrame:AddMessage(message, 1, 0.82, 0)
	if chatToo then
		print("Disorder - Barber: " .. message)
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("BARBER_SHOP_FORCE_CUSTOMIZATIONS_UPDATE")
events:SetScript("OnEvent", function(_, event, name)
	if event == "BARBER_SHOP_FORCE_CUSTOMIZATIONS_UPDATE" then
		ns.OptionsReset()
		return
	end
	if name == ADDON then
		Disorder_BarberDB = Disorder_BarberDB or {}
		ns.db = Disorder_BarberDB
		ns.db.looks = ns.db.looks or {}
		-- Looks saved before HD mode was recorded: the non-HD model has only the five classic options.
		for _, look in ipairs(ns.db.looks) do
			if look.hd == nil then
				look.hd = #look.options > 5
			end
		end
	end
	-- Blizzard's barber screen loads the first time it's needed.
	if ns.db and BarberShopFrame and not ns.panel then
		ns.BuildPanel()
	end
end)
