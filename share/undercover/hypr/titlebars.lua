-- undercover: Windows title bars (light, dark text, ─ □ ✕ on the right),
-- drawn by the hyprbars plugin that undercover loads and later unloads.
-- @FONT@ and @PROFILE@ are filled in by the undercover script.
local U = rawget(_G, "__undercover") or {}
local MIN = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:uc_min", follow = false })']]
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
}
local STYLE = STYLES[@PROFILE@] or STYLES.win10

hl.config({
	plugin = {
		hyprbars = {
			enabled = true,
			bar_height = STYLE.height,
			bar_color = STYLE.bar,
			col = { text = STYLE.text },
			bar_text_font = @FONT@,
			bar_text_size = STYLE.size,
			bar_text_align = "left",
			bar_title_enabled = true,
			bar_padding = STYLE.padding,
			bar_button_padding = STYLE.buttons,
			bar_buttons_alignment = "right",
			bar_part_of_window = true,
			bar_precedence_over_border = true,
			bar_blur = false,
			icon_on_hover = false,
			on_double_click = MAX,
		},
	},
})

-- added right to left
local hb = hl.plugin.hyprbars
local function button(icon, action)
	hb.add_button({ bg_color = STYLE.bar, fg_color = STYLE.text, size = STYLE.button, icon = icon, action = action })
end
button("✕", CLOSE)
button(STYLE.maximize, MAX)
button("─", MIN)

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
