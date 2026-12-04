class_name UiStyleHelper
extends RefCounted

const COL_BG: Color = Color(0.06, 0.08, 0.14, 0.94)
const COL_PANEL: Color = Color(0.09, 0.12, 0.21, 0.95)
const COL_BORDER: Color = Color(0.38, 0.68, 0.86, 1.0)
const COL_GOLD: Color = Color(0.95, 0.78, 0.34, 1.0)
const COL_BTN: Color = Color(0.12, 0.17, 0.28, 1.0)
const COL_BTN_FOCUS: Color = Color(0.18, 0.30, 0.48, 1.0)
const COL_TEXT: Color = Color(0.93, 0.96, 1.0, 1.0)
const COL_MUTED: Color = Color(0.64, 0.74, 0.86, 1.0)


static func make_panel_style(border_col: Color = COL_BORDER) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_PANEL
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


static func style_button(btn: Button, font_size: int = 10) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = COL_BTN
	normal.border_color = COL_BORDER
	normal.set_border_width_all(1)
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 3.0
	normal.content_margin_bottom = 3.0

	var focus_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus_sb.bg_color = COL_BTN_FOCUS
	focus_sb.border_color = COL_GOLD
	focus_sb.set_border_width_all(2)

	var disabled_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_sb.bg_color = Color(0.08, 0.10, 0.16, 0.7)
	disabled_sb.border_color = Color(0.24, 0.30, 0.40, 0.7)

	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", focus_sb)
	btn.add_theme_stylebox_override(&"focus", focus_sb)
	btn.add_theme_stylebox_override(&"pressed", focus_sb)
	btn.add_theme_stylebox_override(&"disabled", disabled_sb)
	btn.add_theme_font_size_override(&"font_size", font_size)
	btn.add_theme_color_override(&"font_color", COL_TEXT)
	btn.add_theme_color_override(&"font_focus_color", COL_GOLD)
	btn.add_theme_color_override(&"font_hover_color", COL_GOLD)
	btn.add_theme_color_override(&"font_disabled_color", Color(0.45, 0.50, 0.58, 1.0))


static func style_label(lbl: Label, font_size: int = 9, color: Color = COL_TEXT) -> void:
	lbl.focus_mode = Control.FOCUS_NONE
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override(&"font_size", font_size)
	lbl.add_theme_color_override(&"font_color", color)
