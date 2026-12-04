class_name UiStyleHelper
extends RefCounted

const FONT_REG: FontFile = preload("res://src/assets/fonts/Silkscreen-Regular.ttf")
const FONT_BOLD: FontFile = preload("res://src/assets/fonts/Silkscreen-Bold.ttf")

const COL_BG: Color = Color(0.05, 0.07, 0.13, 0.92)
const COL_PANEL: Color = Color(0.07, 0.10, 0.17, 0.90)
const COL_BORDER: Color = Color(0.42, 0.72, 0.88, 1.0)
const COL_GOLD: Color = Color(0.98, 0.82, 0.36, 1.0)
const COL_GOLD_DIM: Color = Color(0.74, 0.60, 0.32, 0.92)
const COL_BTN: Color = Color(0.09, 0.13, 0.22, 0.86)
const COL_BTN_FOCUS: Color = Color(0.16, 0.26, 0.42, 0.96)
const COL_TEXT: Color = Color(0.95, 0.97, 1.0, 1.0)
const COL_MUTED: Color = Color(0.68, 0.77, 0.88, 1.0)


static func make_panel_style(border_col: Color = COL_GOLD_DIM) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_PANEL
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.border_width_top = 2
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	return sb


static func style_button(btn: Button, font_size: int = 8) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = COL_BTN
	normal.border_color = Color(0.32, 0.44, 0.62, 0.72)
	normal.set_border_width_all(1)
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 3.0
	normal.content_margin_bottom = 3.0

	var focus_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus_sb.bg_color = COL_BTN_FOCUS
	focus_sb.border_color = COL_GOLD
	focus_sb.set_border_width_all(1)
	focus_sb.border_width_left = 3

	var disabled_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_sb.bg_color = Color(0.06, 0.08, 0.13, 0.55)
	disabled_sb.border_color = Color(0.22, 0.26, 0.34, 0.55)

	btn.add_theme_font_override(&"font", FONT_REG)
	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", focus_sb)
	btn.add_theme_stylebox_override(&"focus", focus_sb)
	btn.add_theme_stylebox_override(&"pressed", focus_sb)
	btn.add_theme_stylebox_override(&"disabled", disabled_sb)
	btn.add_theme_font_size_override(&"font_size", font_size)
	btn.add_theme_color_override(&"font_color", COL_TEXT)
	btn.add_theme_color_override(&"font_focus_color", COL_GOLD)
	btn.add_theme_color_override(&"font_hover_color", COL_GOLD)
	btn.add_theme_color_override(&"font_disabled_color", Color(0.44, 0.49, 0.57, 0.85))


static func style_menu_command(btn: Button, font_size: int = 8) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.04, 0.06, 0.12, 0.58)
	normal.border_color = Color(0.32, 0.44, 0.62, 0.35)
	normal.border_width_left = 2
	normal.border_width_bottom = 1
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 3.0
	normal.content_margin_bottom = 3.0

	var focus_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus_sb.bg_color = Color(0.11, 0.18, 0.31, 0.90)
	focus_sb.border_color = COL_GOLD
	focus_sb.border_width_left = 4
	focus_sb.border_width_bottom = 1

	var disabled_sb: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_sb.bg_color = Color(0.04, 0.06, 0.10, 0.36)
	disabled_sb.border_color = Color(0.20, 0.24, 0.32, 0.30)

	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_font_override(&"font", FONT_BOLD)
	btn.add_theme_stylebox_override(&"normal", normal)
	btn.add_theme_stylebox_override(&"hover", focus_sb)
	btn.add_theme_stylebox_override(&"focus", focus_sb)
	btn.add_theme_stylebox_override(&"pressed", focus_sb)
	btn.add_theme_stylebox_override(&"disabled", disabled_sb)
	btn.add_theme_font_size_override(&"font_size", font_size)
	btn.add_theme_color_override(&"font_color", COL_TEXT)
	btn.add_theme_color_override(&"font_focus_color", COL_GOLD)
	btn.add_theme_color_override(&"font_hover_color", COL_GOLD)
	btn.add_theme_color_override(&"font_disabled_color", Color(0.45, 0.50, 0.58, 0.7))


static func style_label(
	lbl: Label, font_size: int = 8, color: Color = COL_TEXT, bold: bool = false
) -> void:
	lbl.focus_mode = Control.FOCUS_NONE
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override(&"font", FONT_BOLD if bold else FONT_REG)
	lbl.add_theme_font_size_override(&"font_size", font_size)
	lbl.add_theme_color_override(&"font_color", color)
