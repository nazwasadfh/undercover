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
}
for key, value in pairs(PROFILE_LOOK[PROFILE] or {}) do
	LOOK[key] = value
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
	-- Tapping the Windows key opens the start menu, as on Windows.
	U.binds[#U.binds + 1] = hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd(@START_CMD@), { release = true })
end

-- No gaps on any workspace. A rule for the same selector replaces the user's
-- one (Hyprland merges them), so its original values come from the undercover
-- script (`hyprctl workspacerules -j`) and off.lua puts them back.
if U.wsrule_orig == nil then
	U.wsrule_orig = @WSRULE@ or false
end
local ok, rule = pcall(hl.workspace_rule, { workspace = "", gaps_out = 0, gaps_in = 0 })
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
if PROFILE == "win11" then
	local ok, rule = pcall(hl.layer_rule, {
		match = { namespace = "^undercover-(taskbar|start|flyout|quick|notifications|toast)$" },
		blur = true,
		ignore_alpha = 0.3,
	})
	if ok and rule then
		U.layer_rules[#U.layer_rules + 1] = rule
	end
end

U.set = set
_G.__undercover = U
