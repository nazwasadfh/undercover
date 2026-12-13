-- undercover: Windows title bars (light, dark text, ─ □ ✕ on the right),
-- drawn by the hyprbars plugin that undercover loads and later unloads.
-- @FONT@ and @PROFILE@ are filled in by the undercover script.
local MIN = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:uc_min", follow = false })']]
local MAX = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']]
local CLOSE = [[hyprctl dispatch 'hl.dsp.window.close()']]

-- Windows 10: white, 30 px. Windows 11: the light grey of Mica, 32 px, with
-- smaller text and wider caption buttons.
local STYLES = {
	win10 = { height = 30, bar = "rgb(ffffff)", text = "rgb(000000)", size = 10, padding = 12, buttons = 14, button = 24 },
	win11 = { height = 32, bar = "rgb(eef2f7)", text = "rgb(1b1b1b)", size = 9, padding = 14, buttons = 22, button = 26 },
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
button("□", MAX)
button("─", MIN)
