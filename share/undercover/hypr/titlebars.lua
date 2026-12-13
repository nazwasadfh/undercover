-- undercover: Windows title bars (light, dark text, ─ □ ✕ on the right),
-- drawn by the hyprbars plugin that undercover loads and later unloads.
-- @FONT@ and @PROFILE@ are filled in by the undercover script.
local U = rawget(_G, "__undercover") or {}
-- minimized windows: special:uc_min (our taskbar and Dock), or MacShell's
-- special:minimized, whose Dock shows them
local MIN = "hyprctl dispatch 'hl.dsp.window.move({ workspace = \"" .. @MINWS@ .. "\", follow = false })'"
local MAX = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']]
local CLOSE = [[hyprctl dispatch 'hl.dsp.window.close()']]

-- Windows 10: white, 30 px. Windows 11: the light grey of Mica, 32 px, the
-- 12 px title of Windows 11, wider caption buttons and a maximize glyph with
-- rounded corners. On both, a window that is not focused has a grey title.
local STYLES = {
	win10 = {
		height = 30, bar = "rgb(ffffff)", text = "rgb(000000)", inactive = "rgb(999999)",
		size = 10, padding = 12, buttons = 14, button = 24, maximize = "□",
	},
	win11 = {
		height = 32, bar = "rgb(eef2f7)", text = "rgb(1b1b1b)", inactive = "rgb(8a8a8a)",
		size = 12, padding = 14, buttons = 22, button = 26, maximize = "▢",
	},
	-- macOS: the traffic lights on the left (close, minimize, zoom), their
	-- glyphs shown while the pointer is over them, grey on a window in the
	-- back; the title centred, semibold.
	macos = {
		height = 28, bar = "rgb(ebebeb)", text = "rgb(2b2b2b)", inactive = "rgb(a8a8a8)",
		size = 13, weight = 600, padding = 13, buttons = 8, button = 12, align = "center",
		left = true, hover = true, idle = "rgb(d4d4d4)",
		lights = {
			{ "rgb(ff5f57)", "rgb(8c1a10)", "×" },
			{ "rgb(febc2e)", "rgb(985700)", "−" },
			{ "rgb(28c840)", "rgb(0a6517)", "+" },
		},
	},
}
-- macOS in dark mode (MacShell's default): the dark grey title bar of a Mac
-- window, light title, dim grey lights on a window in the back
STYLES.macos_dark = setmetatable({
	bar = "rgb(2c2c2e)", text = "rgb(e6e6e6)", inactive = "rgb(8e8e93)", idle = "rgb(4a4a4d)",
}, { __index = STYLES.macos })
local PROFILE, DARK = @PROFILE@, @DARK@
local STYLE = (DARK and STYLES[PROFILE .. "_dark"]) or STYLES[PROFILE] or STYLES.win10

hl.config({
	plugin = {
		hyprbars = {
			enabled = true,
			bar_height = STYLE.height,
			bar_color = STYLE.bar,
			col = { text = STYLE.text },
			bar_text_font = @FONT@,
			bar_text_size = STYLE.size,
			bar_text_weight = STYLE.weight or 400,
			bar_text_align = STYLE.align or "left",
			bar_title_enabled = true,
			bar_padding = STYLE.padding,
			bar_button_padding = STYLE.buttons,
			bar_buttons_alignment = STYLE.left and "left" or "right",
			inactive_button_color = STYLE.idle or "rgba(00000000)",
			bar_part_of_window = true,
			bar_precedence_over_border = true,
			bar_blur = false,
			icon_on_hover = STYLE.hover or false,
			on_double_click = MAX,
		},
	},
})

-- right aligned: added right to left
local hb = hl.plugin.hyprbars
local function button(icon, action)
	hb.add_button({ bg_color = STYLE.bar, fg_color = STYLE.text, size = STYLE.button, icon = icon, action = action })
end
if STYLE.lights then
	-- left aligned: added left to right
	local actions = { CLOSE, MIN, MAX }
	for i, light in ipairs(STYLE.lights) do
		hb.add_button({ bg_color = light[1], fg_color = light[2], size = STYLE.button, icon = light[3], action = actions[i] })
	end
else
	button("✕", CLOSE)
	button(STYLE.maximize, MAX)
	button("─", MIN)
end

-- The grey title of the windows that are not focused. The rule names a
-- hyprbars effect, so the undercover script turns it off before it unloads
-- the plugin.
if U.title_rule then
	pcall(function() U.title_rule:set_enabled(false) end)
	U.title_rule = nil
end
local ok, rule = pcall(hl.window_rule, { match = { focus = false }, ["hyprbars:title_color"] = STYLE.inactive })
if ok and rule then
	U.title_rule = rule
end
_G.__undercover = U
