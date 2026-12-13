-- undercover: switch the running Hyprland (Lua config) to a Windows look.
-- Sent with `hyprctl eval`. The values it replaces are kept in _G.__undercover
-- inside Hyprland and put back by off.lua. Nothing is written to disk.
-- @PROFILE@ (win10 / win11) and the other @...@ are filled in by the script.
local U = rawget(_G, "__undercover") or {}
local PROFILE = @PROFILE@

local LOOK = {
	["general.gaps_in"] = 0,
	["general.gaps_out"] = 0,
	["general.border_size"] = 1,
	["general.col.active_border"] = "rgba(0078d7ff)",
	["general.col.inactive_border"] = "rgba(4a4a4aff)",
	["decoration.rounding"] = 0,
	["decoration.active_opacity"] = 1.0,
	["decoration.inactive_opacity"] = 1.0,
	["decoration.dim_inactive"] = false,
	["decoration.blur.enabled"] = false,
	["decoration.shadow.enabled"] = true,
	["decoration.shadow.range"] = 14,
	["decoration.shadow.render_power"] = 3,
	["decoration.shadow.color"] = "rgba(00000066)",
	["animations.enabled"] = false,
	-- effects of popular plugins that Windows does not have (skipped when absent)
	["plugin.borders_plus_plus.add_borders"] = 0,
	["plugin.dynamic_cursors.enabled"] = false,
	["plugin.hyprfocus.enable"] = false,
}

-- Windows 11: rounded corners, a soft grey edge, bigger shadows, and blur
-- behind the translucent taskbar and flyouts (acrylic).
local PROFILE_LOOK = {
	win11 = {
		["general.col.active_border"] = "rgba(5c5c5c66)",
		["general.col.inactive_border"] = "rgba(9a9a9a40)",
		["decoration.rounding"] = 8,
		["decoration.rounding_power"] = 2.0,
		["decoration.blur.enabled"] = true,
		["decoration.blur.size"] = 22,
		["decoration.blur.passes"] = 3,
		["decoration.blur.noise"] = 0.02,
		["decoration.blur.contrast"] = 1.0,
		["decoration.blur.brightness"] = 1.0,
		["decoration.blur.vibrancy"] = 0.2,
		["decoration.blur.popups"] = false,
		["decoration.shadow.range"] = 30,
		["decoration.shadow.offset"] = { 0, 6 },
		["decoration.shadow.render_power"] = 3,
		["decoration.shadow.color"] = "rgba(00000047)",
		["decoration.shadow.color_inactive"] = "rgba(00000026)",
	},
	-- macOS: a hairline edge, rounder corners, the big soft shadow of a Mac
	-- window, and vibrancy (blur) behind the menu bar, the Dock and the
	-- popovers and their menus.
	macos = {
		["general.col.active_border"] = "rgba(00000038)",
		["general.col.inactive_border"] = "rgba(00000024)",
		["decoration.rounding"] = 10,
		["decoration.rounding_power"] = 2.0,
		["decoration.blur.enabled"] = true,
		["decoration.blur.size"] = 20,
		["decoration.blur.passes"] = 3,
		["decoration.blur.noise"] = 0.015,
		["decoration.blur.contrast"] = 1.0,
		["decoration.blur.brightness"] = 1.0,
		["decoration.blur.vibrancy"] = 0.3,
		["decoration.blur.popups"] = true,
		["decoration.blur.popups_ignorealpha"] = 0.3,
		["decoration.shadow.range"] = 40,
		["decoration.shadow.render_power"] = 3,
		["decoration.shadow.offset"] = { 0, 12 },
		["decoration.shadow.color"] = "rgba(00000052)",
		["decoration.shadow.color_inactive"] = "rgba(0000002e)",
		-- a Mac focuses the window you click, not the one under the pointer
		-- (scrolling still goes to the window under it), and any window edge
		-- resizes it
		["input.follow_mouse"] = 2,
		["general.resize_on_border"] = true,
		-- windows zoom in and out softly, Spaces slide sideways
		["animations.enabled"] = true,
	},
	-- hackermode: tiled as usual, with gaps; a flat red edge on the window
	-- in front (no gradient), a faint red glow, a little transparency over the
	-- console, and the animations on.
	hackermode = {
		["general.gaps_in"] = 5,
		["general.gaps_out"] = 10,
		["general.border_size"] = 2,
		["general.col.active_border"] = "rgba(ff3347ff)",
		["general.col.inactive_border"] = "rgba(1a2833ff)",
		["decoration.rounding"] = 0,
		["decoration.active_opacity"] = 0.96,
		["decoration.inactive_opacity"] = 0.88,
		["decoration.blur.enabled"] = true,
		["decoration.blur.size"] = 6,
		["decoration.blur.passes"] = 2,
		["decoration.blur.noise"] = 0.04,
		["decoration.blur.contrast"] = 1.2,
		["decoration.blur.brightness"] = 0.7,
		["decoration.blur.vibrancy"] = 0.0,
		["decoration.blur.popups"] = false,
		["decoration.shadow.range"] = 16,
		["decoration.shadow.render_power"] = 2,
		["decoration.shadow.offset"] = { 0, 0 },
		["decoration.shadow.color"] = "rgba(ff334730)",
		["decoration.shadow.color_inactive"] = "rgba(00000000)",
		["animations.enabled"] = true,
	},
}
-- workspace gaps (inner, outer); none on Windows and macOS
local GAPS = { hackermode = { 5, 10 } }
for key, value in pairs(PROFILE_LOOK[PROFILE] or {}) do
	LOOK[key] = value
end
-- macOS in dark mode: the light hairline a dark Mac window has, and a deeper
-- shadow that still reads on a dark desktop
if PROFILE == "macos" and @DARK@ then
	LOOK["general.col.active_border"] = "rgba(ffffff2e)"
	LOOK["general.col.inactive_border"] = "rgba(ffffff1a)"
	LOOK["decoration.shadow.color"] = "rgba(0000008c)"
	LOOK["decoration.shadow.color_inactive"] = "rgba(00000059)"
end

local function set(path, value)
	local root, cur, parts = {}, nil, {}
	for p in path:gmatch("[^.]+") do
		parts[#parts + 1] = p
	end
	cur = root
	for i = 1, #parts - 1 do
		cur[parts[i]] = {}
		cur = cur[parts[i]]
	end
	cur[parts[#parts]] = value
	hl.config(root)
end

-- Remember the user's values once (a second `on` must not overwrite them).
if not U.snapshot then
	U.snapshot = {}
	for key in pairs(LOOK) do
		local ok, value = pcall(hl.get_config, key)
		if ok and value ~= nil then
			U.snapshot[key] = value
		end
	end
end

for key, value in pairs(LOOK) do
	pcall(set, key, value)
end

for _, bind in ipairs(U.binds or {}) do
	pcall(function() bind:remove() end)
end
U.binds = {}
if @START_KEY@ then
	if PROFILE == "hackermode" then
		-- the launcher: Super+E (Super alone stays the user's)
		U.binds[#U.binds + 1] = hl.bind("SUPER + E", hl.dsp.exec_cmd(@START_CMD@))
	else
		-- Tapping the Windows key opens the start menu, as on Windows.
		U.binds[#U.binds + 1] = hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd(@START_CMD@), { release = true })
	end
end

-- No gaps on any workspace. A rule for the same selector replaces the user's
-- one (Hyprland merges them), so its original values come from the undercover
-- script (`hyprctl workspacerules -j`) and off.lua puts them back.
if U.wsrule_orig == nil then
	U.wsrule_orig = @WSRULE@ or false
end
local gaps = GAPS[PROFILE] or { 0, 0 }
local ok, rule = pcall(hl.workspace_rule, { workspace = "", gaps_out = gaps[2], gaps_in = gaps[1] })
if ok then
	pcall(function() rule:set_enabled(true) end)
	U.wsrule = rule
end

-- A maximized window, as on Windows: no border, no shadow, square corners
-- (Windows 11 rounds only the windows that are not maximized).
for _, rule in ipairs(U.rules or {}) do
	pcall(function() rule:set_enabled(false) end)
end
U.rules = {}
do
	local ok, rule = pcall(hl.window_rule, {
		match = { fullscreen_state_internal = 1 },
		rounding = 0,
		border_size = 0,
		no_shadow = true,
	})
	if ok and rule then
		U.rules[#U.rules + 1] = rule
	end
end

-- Acrylic: blur what is behind the translucent parts of our panels.
for _, rule in ipairs(U.layer_rules or {}) do
	pcall(function() rule:set_enabled(false) end)
end
U.layer_rules = {}
local BLURRED = {
	win11 = "^undercover-(taskbar|start|flyout|quick|notifications|toast)$",
	macos = "^undercover-(menubar|dock|spotlight|launchpad|control|notifications|toast|about|auth)$",
	hackermode = "^undercover-(hackbar|terminal|toast|auth)$",
}
if BLURRED[PROFILE] then
	local ok, rule = pcall(hl.layer_rule, {
		match = { namespace = BLURRED[PROFILE] },
		blur = true,
		ignore_alpha = 0.3,
	})
	if ok and rule then
		U.layer_rules[#U.layer_rules + 1] = rule
	end
end

-- MacShell (--macos, when it is found): what its installer would add to
-- hyprland.lua, only for as long as undercover is on. MACSHELL.binds holds
-- just the keys the user has not bound already: { combo, command } pairs.
local MACSHELL = @MACSHELL@
if MACSHELL then
	for _, r in ipairs({
		{ "macdock", { blur = true, ignore_alpha = 0.2, no_anim = true } },
		{ "macspot", { blur = true, ignore_alpha = 0.05, no_anim = true } },
		{ "macbarbg", { blur = true, ignore_alpha = 0.05, no_anim = true } },
		{ "macshot", { no_anim = true } },
	}) do
		local spec = r[2]
		spec.match = { namespace = r[1] }
		local ok, rule = pcall(hl.layer_rule, spec)
		if ok and rule then
			U.layer_rules[#U.layer_rules + 1] = rule
		end
	end
	for _, b in ipairs(MACSHELL.binds or {}) do
		local ok, bind = pcall(hl.bind, b[1], hl.dsp.exec_cmd(b[2]))
		if ok and bind then
			U.binds[#U.binds + 1] = bind
		end
	end
end

-- macOS motion: a window opens with a short zoom from 94 % and a fade,
-- closes the same way a little faster, Spaces slide. The user's own values
-- for these leaves (from `hyprctl animations`, filled in by the script) go
-- back with off.lua.
if PROFILE == "macos" then
	if U.anims_orig == nil then
		U.anims_orig = @ANIMS@ or false
	end
	pcall(hl.curve, "uc_mac", { type = "bezier", points = { { 0.25, 1.0 }, { 0.5, 1.0 } } })
	pcall(hl.curve, "uc_mac_out", { type = "bezier", points = { { 0.4, 0.0 }, { 1.0, 1.0 } } })
	for _, a in ipairs({
		{ leaf = "windowsIn", enabled = true, speed = 2.6, bezier = "uc_mac", style = "popin 94%" },
		{ leaf = "windowsOut", enabled = true, speed = 1.8, bezier = "uc_mac_out", style = "popin 94%" },
		{ leaf = "windowsMove", enabled = true, speed = 2.8, bezier = "uc_mac", style = "slide" },
		{ leaf = "fadeIn", enabled = true, speed = 2.2, bezier = "uc_mac" },
		{ leaf = "fadeOut", enabled = true, speed = 1.6, bezier = "uc_mac_out" },
		{ leaf = "workspacesIn", enabled = true, speed = 4.0, bezier = "uc_mac", style = "slide" },
		{ leaf = "workspacesOut", enabled = true, speed = 4.0, bezier = "uc_mac", style = "slide" },
	}) do
		pcall(hl.animation, a)
	end
end

U.set = set
_G.__undercover = U
