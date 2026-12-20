-- Relationship Editor 1.0.0: pick Jason and Lucia's relationship and the mod
-- holds it: Hot Together, Crazy in Love, Partners in Crime, Running on Empty, or
-- the game's own. A VISE Luau script for GTA VI 1.0.2.1.
--
-- VISE Menu (Insert or F4) > Extensions & Custom Menus > Relationship Editor:
-- click "Relationship" to pick the next one. vise.log lines start with
-- "relationship editor: ".
--
-- By noburu (Fluxer: noburu#5904). https://github.com/noburuboer/gta6-relationship-editor

local EDITION = "editor"
local VERSION = "1.0.0"

-- Settings: what the mod starts with. The menu's choices, once used, win
-- (they are remembered).
local SETTINGS = {
	-- true: the picked relationship is held. false: the game's own relationship.
	hold = true,
	-- "game", "hot_together", "crazy_in_love", "partners_in_crime" or
	-- "running_on_empty".
	choice = "game",
	-- true: a second menu page with test tools, to find which value shows which
	-- relationship.
	test_tools = false,
}

-- The shared body of No Relationship and Relationship Editor. tools/build.py puts each mod's header, its
-- EDITION ("no_relationship" or "editor"), VERSION and SETTINGS in front of this file.
--
-- How (GTA VI 1.0.2.1): Jason and Lucia share one relationship value from 0 to 100 in the game's player
-- manager. A moment after it changes, the game works out the relationship it shows in the pause menu's
-- JASON & LUCIA page (measured in the game, the same going up and down):
--   86 to 100: Hot Together (4/4)        61 to 85: Crazy in Love (3/4)
--   21 to 60: Partners in Crime (2/4)     0 to 20: Running on Empty (1/4)
-- The game's scripts lower the value on events such as a fight between the two. These natives read and
-- write it, as rage.tools' research of 1.0.2.1 names them:
--   PLAYER::_GET_RELATIONSHIP_VALUE   () -> float, 0 to 100
--   PLAYER::_GET_RELATIONSHIP_STATE   () -> int, 0 to 3 (Running on Empty to Hot Together)
--   PLAYER::_SET_RELATIONSHIP_VALUE   (int value, int 0); the game clamps it to 0..100
--   PLAYER::_IS_PROTAGONIST_RELATIONSHIP_LEVEL_LOCKED / _SUPPRESSED () -> bool
-- A held relationship is written back the frame after the game changes it.
--
-- Never called here, because they change the save for good:
--   PLAYER::_LOCK_PROTAGONIST_RELATIONSHIP_LEVEL (0x792FBBF0DA35D0F9): a one-way lock; the game has no unlock.
--   PLAYER::_PERMANENTLY_SUPPRESS_PROTAGONIST_RELATIONSHIP (0x5D4685E6C5EFEE4F): turns the relationship off for good.
--   PLAYER::_SET_RELATIONSHIP_STATE (0x3F29BC097139E9E0): writes the shown relationship itself, past the value.
-- The limits the story puts on the value (PLAYER::_SET_RELATIONSHIP_VALUE_LOWER_BOUND / _UPPER_BOUND) are left
-- alone: while the story limits it, the mod holds the nearest value the story allows. While the story locks or
-- suppresses the relationship, the mod waits.

local NO_REL = EDITION == "no_relationship"
local MOD = if NO_REL then "No Relationship" else "Relationship Editor"
local LOG = if NO_REL then "no relationship: " else "relationship editor: "
local EDITOR_ALIVE = "relationship_editor.alive" -- the editor says so every 2 s; No Relationship then leaves it to the editor

local GET_VALUE = "0x90E741FD01D39097"
local GET_STATE = "0x079CC8ACD422F8FD"
local SET_VALUE = "0xE511D254B392363D"
local IS_LOCKED = "0x7FDE211BF54D8DD8"
local IS_SUPPRESSED = "0xD91F18C8268DCF73"
local SCREEN_FADED_OUT = "0x20D007B80AB8D37F" -- CAMERA::IS_SCREEN_FADED_OUT
local LOADING_SCREEN = "0x6F9A64F38E2B40A7" -- DLC::GET_IS_LOADING_SCREEN_ACTIVE

local VALUE_MIN = 0
local VALUE_MAX = 100
local NEAR = 0.5 -- a value within this of the target counts as held
local RETRY_AFTER_S = 10 -- after the game refuses REFUSED_IN_A_ROW writes in a row, wait this long and try again
local REFUSED_IN_A_ROW = 30
local LOG_EVERY_S = 1

type Tier = { id: string, name: string, state: number, low: number, high: number, value: number }
-- The four relationships, best first: the game's state for each, its value range, and the value the mod
-- writes when it brings the relationship back into that range (the middle; the top for Hot Together).
local TIERS: { Tier } = {
	{ id = "hot_together", name = "Hot Together", state = 3, low = 86, high = 100, value = 100 },
	{ id = "crazy_in_love", name = "Crazy in Love", state = 2, low = 61, high = 85, value = 73 },
	{ id = "partners_in_crime", name = "Partners in Crime", state = 1, low = 21, high = 60, value = 40 },
	{ id = "running_on_empty", name = "Running on Empty", state = 0, low = 0, high = 20, value = 10 },
}
local TIER_BY_ID: { [string]: Tier } = {}
local TIER_BY_STATE: { [number]: Tier } = {}
for _, t in TIERS do
	TIER_BY_ID[t.id] = t
	TIER_BY_STATE[t.state] = t
end
local GAME = "game" -- the editor's choice that leaves the relationship to the game
local TEST = "test" -- the test tools' choice: a value of their own
local TEST_VALUES = { 100, 90, 80, 70, 60, 50, 40, 30, 20, 10, 0 }

local clock = 0

local function log(text: string)
	vise.log(LOG .. text)
end

local warned: { [string]: boolean } = {}
local function call(name: string, sig: string, ...: any): (boolean, any)
	local ok, a = pcall(vise.native.call, name, sig, ...)
	if not ok then
		if not warned[name] then
			warned[name] = true
			log(name .. " failed: " .. tostring(a))
		end
		return false, nil
	end
	return true, a
end

local function stored(key: string, default: any): any
	local ok, v = pcall(vise.storage.get, key)
	if ok and v ~= nil and type(v) == type(default) then
		return v
	end
	local s = (SETTINGS :: any)[key]
	if s ~= nil and type(s) == type(default) then
		return s
	end
	return default
end

local function remember(key: string, value: any)
	pcall(vise.storage.set, key, value)
end

local function num(v: any): string
	if type(v) ~= "number" then
		return tostring(v)
	end
	return string.format("%.1f", v)
end

local function notice(title: string, body: string, seconds: number?)
	local gameui = (vise :: any).gameui
	if gameui == nil or type(gameui.notice) ~= "function" then
		return
	end
	pcall(gameui.notice, "tip", title, body, nil, seconds or 5)
end

-- "VISE 0.9.1 on windows", for the log: which VISE and system a report comes from.
local function vise_text(): string
	local ok_v, info = pcall(function()
		return (vise :: any).version()
	end)
	local ok_p, platform = pcall(function()
		return (vise :: any).platform()
	end)
	local version = if ok_v and type(info) == "table" and info.version ~= nil then tostring(info.version) else "?"
	return "VISE " .. version .. " on " .. (if ok_p and platform ~= nil then tostring(platform) else "?")
end

-- ---------------------------------------------------------------------------
-- Reading and holding the relationship

type Reading = { value: number, state: any }

local function read(): Reading?
	local ok, v = call(GET_VALUE, "->f32")
	if not ok or type(v) ~= "number" or v ~= v then
		return nil
	end
	local _, state = call(GET_STATE, "->i32")
	return { value = v, state = state }
end

local function flag(hash: string): boolean
	local ok, b = call(hash, "->b")
	return ok and b == true
end

-- "Hot Together (4/4), value 100.0", as the game shows it.
local function shown(r: Reading?): string
	if r == nil then
		return "no relationship now"
	end
	local t = if type(r.state) == "number" then TIER_BY_STATE[r.state] else nil
	local name = if t ~= nil then string.format("%s (%d/4)", t.name, t.state + 1) else "state " .. tostring(r.state)
	local extra = {}
	if flag(IS_LOCKED) then
		table.insert(extra, "locked by the story")
	end
	if flag(IS_SUPPRESSED) then
		table.insert(extra, "suppressed by the story")
	end
	return name .. ", value " .. num(r.value) .. (if #extra > 0 then ", " .. table.concat(extra, ", ") else "")
end

local function write(value: number)
	call(SET_VALUE, "i32,u32->", math.floor(value + 0.5), 0)
end

local on = true
local choice = GAME -- GAME, TEST or a tier id
local test_value = VALUE_MAX
if NO_REL then
	on = stored("enabled", true)
	choice = "hot_together"
else
	on = stored("hold", true)
	local c = stored("choice", GAME)
	choice = if c == GAME or TIER_BY_ID[c] ~= nil then c else GAME
end

local function choice_name(): string
	if choice == GAME then
		return "Game's own"
	elseif choice == TEST then
		return "test value " .. tostring(test_value)
	end
	local t = TIER_BY_ID[choice]
	return if t ~= nil then t.name else choice
end

-- What the relationship is held at now: the range it must stay in and the value written when it leaves it.
-- No Relationship holds the top value itself, so nothing the game counts makes it lower at all.
local function target(): (number?, number?, number?)
	if choice == TEST then
		return test_value, test_value, test_value
	end
	local t = TIER_BY_ID[choice]
	if t == nil then
		return nil, nil, nil
	end
	if NO_REL then
		return VALUE_MAX, VALUE_MAX, VALUE_MAX
	end
	return t.low, t.high, t.value
end

local hold_state = {
	refused = 0,
	retry_at = -math.huge,
	held = 0,
	last_log = -math.huge,
	limited_to = nil :: number?,
	paused_by = nil :: string?,
}

-- Writes the held relationship back when the game changed it.
local function hold()
	local low, high, value = target()
	if low == nil or high == nil or value == nil or clock < hold_state.retry_at then
		return
	end
	-- The story locks or suppresses the relationship in some parts of the game: the mod waits then.
	local why: string? = nil
	if flag(IS_SUPPRESSED) then
		why = "suppressed"
	elseif flag(IS_LOCKED) then
		why = "locked"
	end
	if why ~= hold_state.paused_by then
		hold_state.paused_by = why
		log(if why ~= nil then "the story has the relationship " .. why .. " now: the mod waits" else "the relationship is free again")
	end
	if why ~= nil then
		return
	end
	local ok, v = call(GET_VALUE, "->f32")
	if not ok or type(v) ~= "number" or v ~= v then
		return
	end
	if v >= low - NEAR and v <= high + NEAR then
		hold_state.refused = 0
		return
	end
	write(value)
	local ok_after, after = call(GET_VALUE, "->f32")
	if not ok_after or type(after) ~= "number" then
		return
	end
	if after >= low - NEAR and after <= high + NEAR then
		hold_state.refused = 0
		hold_state.held += 1
		hold_state.limited_to = nil
		if clock - hold_state.last_log >= LOG_EVERY_S then
			hold_state.last_log = clock
			log(string.format("the game set the value to %s, held at %s", num(v), num(after)))
		end
	elseif math.abs(after - v) > NEAR then
		-- It moved, but not all the way: the story limits the value now. Keep the nearest value it allows.
		hold_state.refused = 0
		if hold_state.limited_to == nil or math.abs(hold_state.limited_to - after) > NEAR then
			hold_state.limited_to = after
			log(string.format("the story limits the value to %s now (wanted %s)", num(after), num(value)))
		end
	else
		hold_state.refused += 1
		if hold_state.refused >= REFUSED_IN_A_ROW then
			hold_state.refused = 0
			hold_state.retry_at = clock + RETRY_AFTER_S
			log(string.format("the game does not take %s now (it keeps %s): trying again in %d s", num(value), num(after), RETRY_AFTER_S))
		end
	end
end

-- ---------------------------------------------------------------------------
-- Test tools (Relationship Editor with SETTINGS.test_tools = true)

-- The slow sweep: the game works out the shown relationship a moment after the value changes, so this sets each
-- value from 100 down to 0 and back up, waits a little at each, and logs the ranges in both directions. The value
-- is put back at the end.
local SWEEP_WAIT_S = 0.35
local sweep = {
	running = false,
	start = 0,
	v = VALUE_MAX,
	dir = -1,
	since = 0,
	last = nil :: string?,
	from = VALUE_MAX,
	lines = {} :: { string },
}

local function sweep_close(to: number)
	local lo, hi = math.min(sweep.from, to), math.max(sweep.from, to)
	table.insert(sweep.lines, string.format("%s %d to %d: %s", if sweep.dir < 0 then "down" else "up", lo, hi, sweep.last or "?"))
end

local function sweep_begin()
	local r = read()
	if r == nil then
		notice(MOD .. " test", "No relationship value now. Try again in the open world.", 6)
		return
	end
	sweep.running = true
	sweep.start = r.value
	sweep.v = VALUE_MAX
	sweep.dir = -1
	sweep.last = nil
	sweep.lines = {}
	write(sweep.v)
	sweep.since = clock
	log("sweep: start, " .. shown(r))
	notice(MOD .. " test", "Every value from 100 to 0 and back, about a minute. The value is put back at the end.", 8)
end

local function sweep_step()
	if clock - sweep.since < SWEEP_WAIT_S then
		return
	end
	local r = read()
	local key = if r then string.format("state %s", tostring(r.state)) else "no reading"
	if sweep.last == nil then
		sweep.last = key
		sweep.from = sweep.v
	elseif key ~= sweep.last then
		sweep_close(sweep.v - sweep.dir)
		sweep.last = key
		sweep.from = sweep.v
	end
	if (sweep.dir < 0 and sweep.v <= VALUE_MIN) or (sweep.dir > 0 and sweep.v >= VALUE_MAX) then
		sweep_close(sweep.v)
		if sweep.dir < 0 then
			sweep.dir = 1
			sweep.last = nil
			sweep.since = clock
			return
		end
		for _, line in sweep.lines do
			log("sweep: " .. line)
		end
		write(sweep.start)
		sweep.running = false
		log("sweep: done, put back to " .. num(sweep.start))
		notice(MOD .. " test", table.concat(sweep.lines, "\n"), 15)
		return
	end
	sweep.v += sweep.dir
	write(sweep.v)
	sweep.since = clock
end

-- ---------------------------------------------------------------------------
-- The menu: VISE Menu (Insert or F4) > Extensions & Custom Menus

local want: { [string]: boolean } = {}
local bridge: any = nil
local page: any = nil
local test_page: any = nil
local test_index = 0
local value_before_test: number? = nil

local function label(): string
	return "Relationship: " .. choice_name()
end

local ok_lib, MenuBridge = pcall(function()
	return require("menu_bridge")
end)
if ok_lib and type(MenuBridge) == "table" then
	local ok_menu, menu_error = pcall(function()
		bridge = MenuBridge.new()
		if NO_REL then
			page = bridge:add_menu("no_relationship", "No Relationship",
				"Jason and Lucia stay Hot Together. Nothing the game counts makes their relationship worse.")
			page:add_toggle("enabled", "Keep them Hot Together", "Off: the game's own relationship again, from where it is.", on, function(value: boolean)
				on = value
				remember("enabled", value)
				log(if value then "on" else "off: the game's own relationship")
			end)
		else
			page = bridge:add_menu("relationship_editor", "Relationship Editor",
				"Pick Jason and Lucia's relationship. The mod holds what you pick.")
			page:add_toggle("hold", "Hold the picked relationship", "Off: the game's own relationship again, from where it is.", on, function(value: boolean)
				on = value
				remember("hold", value)
				log(if value then "holding the picked relationship" else "off: the game's own relationship")
			end)
			page:add_action("pick", label(),
				"Click for the next one: Game's own, Hot Together, Crazy in Love, Partners in Crime, Running on Empty.", function()
					want.pick = true
				end)
		end
		page:add_action("show", "Show the relationship", "What the game shows now, and its value (also in vise.log).", function()
			want.show = true
		end)
		if not NO_REL and stored("test_tools", false) then
			local tools = bridge:add_menu("relationship_editor_tests", "Relationship Editor: test tools",
				"Help to find which value shows which relationship.")
			tools:add_action("sweep", "Find the relationship steps",
				"Sets every value from 100 to 0 and back, a moment each, and logs where the relationship changes. The value is put back.", function()
					want.sweep = true
				end)
			tools:add_action("test", "Next test value: " .. tostring(TEST_VALUES[1]),
				"Holds the next test value. Look at the pause menu's JASON & LUCIA page.", function()
					want.test = true
				end)
			tools:add_action("restore", "Back to the value before the test", "Stops the test and puts the value back.", function()
				want.restore = true
			end)
			test_page = tools
		end
		bridge:sync(true)
	end)
	if not ok_menu then
		bridge = nil
		log("no menu (" .. tostring(menu_error) .. "): the settings at the top of the file apply")
	end
end

local function next_choice()
	local order = { GAME }
	for _, t in TIERS do
		table.insert(order, t.id)
	end
	local at = 0
	for i, id in order do
		if id == choice then
			at = i
		end
	end
	choice = order[at % #order + 1]
	remember("choice", choice)
	hold_state.refused = 0
	hold_state.retry_at = -math.huge
	if page ~= nil then
		page:set_label("pick", label())
	end
	log("picked: " .. choice_name())
	notice(MOD, label(), 4)
end

local function run_menu_actions()
	if want.pick then
		want.pick = nil
		next_choice()
	end
	if want.show then
		want.show = nil
		local line = shown(read())
		log("now: " .. line .. "; holding: " .. (if on then choice_name() else "nothing (off)"))
		notice(MOD, line .. "\nHolding: " .. (if on then choice_name() else "nothing (off)"), 8)
	end
	if want.sweep then
		want.sweep = nil
		if not sweep.running then
			sweep_begin()
		end
	end
	if want.test then
		want.test = nil
		if value_before_test == nil then
			local r = read()
			value_before_test = if r then r.value else nil
		end
		test_index = test_index % #TEST_VALUES + 1
		test_value = TEST_VALUES[test_index]
		choice = TEST
		on = true
		hold_state.refused = 0
		hold_state.retry_at = -math.huge
		hold()
		local body = string.format("Test value %d. Look at the pause menu's JASON & LUCIA page.", test_value)
		log("test: value " .. tostring(test_value))
		notice(MOD .. " test", body, 8)
		if test_page ~= nil then
			test_page:set_label("test", "Next test value: " .. tostring(TEST_VALUES[test_index % #TEST_VALUES + 1]))
		end
	end
	if want.restore then
		want.restore = nil
		choice = stored("choice", GAME)
		if TIER_BY_ID[choice] == nil then
			choice = GAME
		end
		on = stored("hold", true)
		if value_before_test ~= nil then
			write(value_before_test)
			log("test over: put back to " .. num(value_before_test))
			notice(MOD .. " test", "Test over: the relationship is back to " .. num(value_before_test) .. ".", 6)
			value_before_test = nil
		end
		test_index = 0
		if test_page ~= nil then
			test_page:set_label("test", "Next test value: " .. tostring(TEST_VALUES[1]))
		end
	end
end

-- ---------------------------------------------------------------------------
-- Every frame

local started = false
local greeted = false
local editor_seen_at = -math.huge
local editor_said_at = -math.huge
local paused_logged = false
local menu_sync_s = 0
local last_state: any = nil

if NO_REL then
	local events = (vise :: any).events
	if events ~= nil and type(events.on) == "function" then
		pcall(events.on, EDITOR_ALIVE, function(_payload: any)
			editor_seen_at = clock
		end)
	end
end

local function screen_black(): boolean
	local ok1, faded = call(SCREEN_FADED_OUT, "->b")
	local ok2, loading = call(LOADING_SCREEN, "->b")
	return (ok1 and faded == true) or (ok2 and loading == true)
end

vise.on_tick(function(dt: number)
	local step = if dt > 0 and dt < 1 then dt else 1 / 60
	clock += step
	if bridge ~= nil then
		pcall(function()
			bridge:poll()
			menu_sync_s += step
			if bridge:is_dirty() and menu_sync_s >= 0.25 then
				menu_sync_s = 0
				bridge:sync(false)
			end
		end)
	end
	if not vise.native.available() then
		return
	end
	if not started then
		started = true
		log(string.format("%s %s %s (%s); %s", MOD, VERSION, if on then "on" else "off", vise_text(), shown(read())))
	end
	run_menu_actions()
	if sweep.running then
		sweep_step()
		return
	end

	if not on then
		return
	end
	if not NO_REL and clock - editor_said_at >= 2 then
		editor_said_at = clock
		local events = (vise :: any).events
		if events ~= nil and type(events.emit) == "function" then
			pcall(events.emit, EDITOR_ALIVE, { version = 1 })
		end
	end
	if NO_REL and clock - editor_seen_at < 5 then
		if not paused_logged then
			paused_logged = true
			log("Relationship Editor is installed too: it decides the relationship, No Relationship waits")
		end
		return
	end
	paused_logged = false

	hold()

	-- The shown relationship changed (by the game or by the mod): one log line.
	local _, state = call(GET_STATE, "->i32")
	if state ~= last_state then
		if last_state ~= nil then
			log("the game shows " .. shown(read()) .. " now")
		end
		last_state = state
	end

	if not greeted and not screen_black() and read() ~= nil then
		greeted = true
		if NO_REL then
			notice(MOD, "Jason and Lucia stay Hot Together. VISE Menu (Insert or F4) > Extensions & Custom Menus to switch it off.", 6)
		else
			notice(MOD, label() .. "\nVISE Menu (Insert or F4) > Extensions & Custom Menus to pick.", 6)
		end
	end
end)
