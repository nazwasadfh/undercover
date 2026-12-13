-- undercover: Windows 10 title bars (white, black text, ─ □ ✕ on the right),
-- drawn by the hyprbars plugin that undercover loads and later unloads.
-- @FONT@ is filled in by the undercover script.
local MIN = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:uc_min", follow = false })']]
local MAX = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']]
local CLOSE = [[hyprctl dispatch 'hl.dsp.window.close()']]

hl.config({
	plugin = {
		hyprbars = {
			enabled = true,
			bar_height = 30,
			bar_color = "rgb(ffffff)",
			col = { text = "rgb(000000)" },
			bar_text_font = @FONT@,
			bar_text_size = 10,
			bar_text_align = "left",
			bar_title_enabled = true,
			bar_padding = 12,
			bar_button_padding = 14,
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
hb.add_button({ bg_color = "rgb(ffffff)", fg_color = "rgb(000000)", size = 24, icon = "✕", action = CLOSE })
hb.add_button({ bg_color = "rgb(ffffff)", fg_color = "rgb(000000)", size = 24, icon = "□", action = MAX })
hb.add_button({ bg_color = "rgb(ffffff)", fg_color = "rgb(000000)", size = 24, icon = "─", action = MIN })
