extends CanvasLayer

const TITLE_BG: Texture2D = preload("res://src/assets/sprites/title_bg.png")
const BGM_MENU: AudioStream = preload("res://src/assets/music/bgm_menu.ogg")
const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const PORTRAIT_KAELEN: Texture2D = preload("res://src/assets/portraits/portrait_kaelen.png")
const STYLE_SHEETS: Array[Texture2D] = [
	preload("res://src/assets/sprites/kaelen_sheet.png"),
	preload("res://src/assets/sprites/kaelen_guerreiro_sheet.png"),
	preload("res://src/assets/sprites/kaelen_arcanista_sheet.png"),
]
const STYLES: Array[BattleStyleData] = [
	preload("res://src/data/style_espadachim.tres"),
	preload("res://src/data/style_guerreiro.tres"),
	preload("res://src/data/style_arcanista.tres"),
]

var _style_idx: int = 0
var _anim_timer: float = 0.0
var _focus_guard: UiFocusGuard
var _menu_box: PanelContainer
var _options_panel: OptionsPanel
var _style_btn: Button
var _style_desc: Label
var _sprite_preview: TextureRect
var _sprite_atlas: AtlasTexture
var _new_game_btn: Button
var _continue_btn: Button
var _options_btn: Button
var _quit_btn: Button


func _ready() -> void:
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_build_ui()
	EventBus.music_requested.emit(BGM_MENU, 0.6)
	EventBus.ambience_requested.emit(null, 0.4)
	_refresh_buttons()
	_focus_guard.focus_first_deferred()


func _process(delta: float) -> void:
	_anim_timer += delta
	if _sprite_atlas != null:
		var col_idx: int = 0 if int(_anim_timer * 2.4) % 2 == 0 else 1
		_sprite_atlas.region = Rect2(float(col_idx * 32), 0.0, 32.0, 32.0)


func _build_ui() -> void:
	var bg_tex: TextureRect = TextureRect.new()
	bg_tex.texture = TITLE_BG
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	bg_tex.focus_mode = Control.FOCUS_NONE
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)

	var scrim: ColorRect = ColorRect.new()
	scrim.color = Color(0.03, 0.05, 0.10, 0.46)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.focus_mode = Control.FOCUS_NONE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 18.0
	root_vbox.offset_right = -18.0
	root_vbox.offset_top = 10.0
	root_vbox.offset_bottom = -8.0
	root_vbox.add_theme_constant_override(&"separation", 6)
	add_child(root_vbox)

	var title: Label = Label.new()
	title.text = "VAELARETH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(title, 22, UiStyleHelper.COL_GOLD)
	title.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.14, 1.0))
	title.add_theme_constant_override(&"outline_size", 4)
	root_vbox.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "VESTIGIO DO TERCEIRO DESPERTAR  —  ATO I: GEADA RUBRA"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(subtitle, 9, Color(0.65, 0.94, 1.0, 1.0))
	subtitle.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.14, 1.0))
	subtitle.add_theme_constant_override(&"outline_size", 2)
	root_vbox.add_child(subtitle)

	var mid_hbox: HBoxContainer = HBoxContainer.new()
	mid_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_theme_constant_override(&"separation", 10)
	root_vbox.add_child(mid_hbox)

	# Left: Kaelen portrait + animated live style sprite preview
	var hero_panel: PanelContainer = PanelContainer.new()
	hero_panel.focus_mode = Control.FOCUS_NONE
	hero_panel.custom_minimum_size = Vector2(204.0, 0.0)
	var hero_sb: StyleBoxFlat = UiStyleHelper.make_panel_style()
	hero_sb.bg_color = Color(0.07, 0.10, 0.18, 0.86)
	hero_panel.add_theme_stylebox_override(&"panel", hero_sb)
	mid_hbox.add_child(hero_panel)

	var hero_vbox: VBoxContainer = VBoxContainer.new()
	hero_vbox.add_theme_constant_override(&"separation", 4)
	hero_panel.add_child(hero_vbox)

	var hero_hdr: Label = Label.new()
	hero_hdr.text = "KAELEN — BATEDOR DA TORRE"
	hero_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(hero_hdr, 8, UiStyleHelper.COL_GOLD)
	hero_vbox.add_child(hero_hdr)

	var preview_row: HBoxContainer = HBoxContainer.new()
	preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
	preview_row.add_theme_constant_override(&"separation", 12)
	hero_vbox.add_child(preview_row)

	var portrait: TextureRect = TextureRect.new()
	portrait.texture = PORTRAIT_KAELEN
	portrait.custom_minimum_size = Vector2(56.0, 56.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_row.add_child(portrait)

	_sprite_atlas = AtlasTexture.new()
	_sprite_atlas.atlas = STYLE_SHEETS[0]
	_sprite_atlas.region = Rect2(0.0, 0.0, 32.0, 32.0)

	_sprite_preview = TextureRect.new()
	_sprite_preview.texture = _sprite_atlas
	_sprite_preview.custom_minimum_size = Vector2(56.0, 56.0)
	_sprite_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_row.add_child(_sprite_preview)

	_style_desc = Label.new()
	_style_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_style_desc, 8, UiStyleHelper.COL_TEXT)
	hero_vbox.add_child(_style_desc)

	# Right: Menu actions
	_menu_box = PanelContainer.new()
	_menu_box.focus_mode = Control.FOCUS_NONE
	_menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var menu_sb: StyleBoxFlat = UiStyleHelper.make_panel_style()
	menu_sb.bg_color = Color(0.07, 0.10, 0.18, 0.86)
	_menu_box.add_theme_stylebox_override(&"panel", menu_sb)
	mid_hbox.add_child(_menu_box)

	var btn_vbox: VBoxContainer = VBoxContainer.new()
	btn_vbox.add_theme_constant_override(&"separation", 5)
	btn_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_box.add_child(btn_vbox)

	_new_game_btn = _make_btn("Novo Jogo (Ato I: Geada Rubra)", _on_new_game_pressed)
	btn_vbox.add_child(_new_game_btn)

	_continue_btn = _make_btn("Continuar (Slot 0)", _on_continue_pressed)
	btn_vbox.add_child(_continue_btn)

	_style_btn = _make_btn("Estilo: Espadachim Arcano", _on_cycle_style_pressed)
	btn_vbox.add_child(_style_btn)

	_options_btn = _make_btn("Opcoes (Audio / Fullscreen / CRT)", _on_options_pressed)
	btn_vbox.add_child(_options_btn)

	_quit_btn = _make_btn("Sair", _on_quit_pressed)
	btn_vbox.add_child(_quit_btn)

	var footer: Label = Label.new()
	footer.text = "WASD/Setas: Navegar | J/Espaco/Enter: Confirmar | F11: Tela Cheia | Controle SDL3"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(footer, 8, Color(0.84, 0.90, 0.98, 0.95))
	footer.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	footer.add_theme_constant_override(&"outline_size", 2)
	root_vbox.add_child(footer)

	_options_panel = OptionsPanel.new()
	_options_panel.set_anchors_preset(Control.PRESET_CENTER)
	_options_panel.offset_left = -165.0
	_options_panel.offset_right = 165.0
	_options_panel.offset_top = -105.0
	_options_panel.offset_bottom = 105.0
	_options_panel.dismissed.connect(_on_options_dismissed)
	add_child(_options_panel)

	_update_style_display()


func _make_btn(label: String, callback: Callable) -> Button:
	var b: Button = Button.new()
	b.text = label
	UiStyleHelper.style_button(b, 9)
	b.pressed.connect(callback)
	b.focus_entered.connect(_play_move)
	return b


func _refresh_buttons() -> void:
	_continue_btn.disabled = not SaveManager.has_slot(0)
	var list: Array[Control] = [
		_new_game_btn,
		_continue_btn,
		_style_btn,
		_options_btn,
		_quit_btn,
	]
	_focus_guard.bind_vertical_cycle(list)


func _update_style_display() -> void:
	var st: BattleStyleData = STYLES[_style_idx]
	_style_btn.text = "Estilo: < %s >" % st.display_name
	if _sprite_atlas != null:
		_sprite_atlas.atlas = STYLE_SHEETS[_style_idx]
	var hp_val: int = st.stats.max_hp if st.stats != null else 100
	var dmg_val: int = st.stats.attack_damage if st.stats != null else 18
	var perk: String = "Combo veloz"
	if st.style_id == "guerreiro_midreth":
		perk = "Golpe amplo pesado"
	elif st.style_id == "arcanista_forca":
		perk = "Dispara Rajada Astral"
	_style_desc.text = "%s\nHP: %d | ATQ: %d | %s" % [st.subtitle, hp_val, dmg_val, perk]


func _on_new_game_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.start_new_game(STYLES[_style_idx].style_id)


func _on_continue_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.continue_saved_game()


func _on_cycle_style_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_style_idx = (_style_idx + 1) % STYLES.size()
	_update_style_display()


func _on_options_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_focus_guard.set_active(false)
	_options_panel.open_panel()


func _on_options_dismissed() -> void:
	_focus_guard.set_active(true)
	_options_btn.grab_focus.call_deferred()


func _on_quit_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	get_tree().quit(0)


func _play_move() -> void:
	EventBus.ui_sfx_requested.emit(SFX_MOVE)
