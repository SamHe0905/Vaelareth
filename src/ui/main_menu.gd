extends CanvasLayer

const BGM_MENU: AudioStream = preload("res://src/assets/music/bgm_menu.ogg")
const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const PORTRAIT_KAELEN: Texture2D = preload("res://src/assets/portraits/portrait_kaelen.png")
const STYLES: Array[BattleStyleData] = [
	preload("res://src/data/style_espadachim.tres"),
	preload("res://src/data/style_guerreiro.tres"),
	preload("res://src/data/style_arcanista.tres"),
]

var _style_idx: int = 0
var _focus_guard: UiFocusGuard
var _menu_box: PanelContainer
var _options_panel: OptionsPanel
var _style_btn: Button
var _style_desc: Label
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


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.05, 0.07, 0.13, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.focus_mode = Control.FOCUS_NONE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var top_glow: ColorRect = ColorRect.new()
	top_glow.color = Color(0.10, 0.20, 0.34, 0.42)
	top_glow.position = Vector2(0.0, 0.0)
	top_glow.size = Vector2(480.0, 86.0)
	top_glow.focus_mode = Control.FOCUS_NONE
	top_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_glow)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 20.0
	root_vbox.offset_right = -20.0
	root_vbox.offset_top = 12.0
	root_vbox.offset_bottom = -10.0
	root_vbox.add_theme_constant_override(&"separation", 8)
	add_child(root_vbox)

	var title: Label = Label.new()
	title.text = "VAELARETH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(title, 20, UiStyleHelper.COL_GOLD)
	root_vbox.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "VESTIGIO DO TERCEIRO DESPERTAR  —  ATO I: GEADA RUBRA"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(subtitle, 9, Color(0.45, 0.88, 0.96, 1.0))
	root_vbox.add_child(subtitle)

	var mid_hbox: HBoxContainer = HBoxContainer.new()
	mid_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hbox.add_theme_constant_override(&"separation", 12)
	root_vbox.add_child(mid_hbox)

	# Left: Kaelen portrait + style preview
	var hero_panel: PanelContainer = PanelContainer.new()
	hero_panel.focus_mode = Control.FOCUS_NONE
	hero_panel.custom_minimum_size = Vector2(195.0, 0.0)
	hero_panel.add_theme_stylebox_override(&"panel", UiStyleHelper.make_panel_style())
	mid_hbox.add_child(hero_panel)

	var hero_vbox: VBoxContainer = VBoxContainer.new()
	hero_vbox.add_theme_constant_override(&"separation", 5)
	hero_panel.add_child(hero_vbox)

	var hero_hdr: Label = Label.new()
	hero_hdr.text = "KAELEN — BATEDOR DA TORRE"
	hero_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(hero_hdr, 8, UiStyleHelper.COL_GOLD)
	hero_vbox.add_child(hero_hdr)

	var portrait_center: CenterContainer = CenterContainer.new()
	portrait_center.focus_mode = Control.FOCUS_NONE
	hero_vbox.add_child(portrait_center)

	var portrait: TextureRect = TextureRect.new()
	portrait.texture = PORTRAIT_KAELEN
	portrait.custom_minimum_size = Vector2(64.0, 64.0)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_center.add_child(portrait)

	_style_desc = Label.new()
	_style_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_style_desc, 8, UiStyleHelper.COL_MUTED)
	hero_vbox.add_child(_style_desc)

	# Right: Menu actions
	_menu_box = PanelContainer.new()
	_menu_box.focus_mode = Control.FOCUS_NONE
	_menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_box.add_theme_stylebox_override(&"panel", UiStyleHelper.make_panel_style())
	mid_hbox.add_child(_menu_box)

	var btn_vbox: VBoxContainer = VBoxContainer.new()
	btn_vbox.add_theme_constant_override(&"separation", 6)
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
	UiStyleHelper.style_label(footer, 8, UiStyleHelper.COL_MUTED)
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
	var hp_val: int = st.stats.max_hp if st.stats != null else 100
	var dmg_val: int = st.stats.attack_damage if st.stats != null else 18
	_style_desc.text = "%s\nHP: %d  |  ATQ: %d" % [st.subtitle, hp_val, dmg_val]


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
