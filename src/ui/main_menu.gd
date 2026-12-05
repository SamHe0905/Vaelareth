extends CanvasLayer

const TITLE_BG: Texture2D = preload("res://src/assets/sprites/title_bg.png")
const LOGO_TEX: Texture2D = preload("res://src/assets/sprites/logo_vaelareth.png")
const BGM_MENU: AudioStream = preload("res://src/assets/music/bgm_menu.ogg")
const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const PORTRAIT_KAELEN: Texture2D = preload("res://src/assets/portraits/portrait_kaelen.png")
const STYLE_SPRITES: Array[Texture2D] = [
	preload("res://src/assets/sprites/kaelen_espadachim.png"),
	preload("res://src/assets/sprites/kaelen_guerreiro.png"),
	preload("res://src/assets/sprites/kaelen_arcanista.png"),
]
const STYLES: Array[BattleStyleData] = [
	preload("res://src/data/style_espadachim.tres"),
	preload("res://src/data/style_guerreiro.tres"),
	preload("res://src/data/style_arcanista.tres"),
]

var _style_idx: int = 0
var _anim_timer: float = 0.0
var _focus_guard: UiFocusGuard
var _logo_rect: TextureRect
var _options_panel: OptionsPanel
var _prologue_modal: PrologueIntroModal
var _save_slot_modal: SaveSlotModal
var _style_btn: Button
var _style_name_lbl: Label
var _style_desc: Label
var _sprite_preview: TextureRect
var _new_game_btn: Button
var _continue_btn: Button
var _boss_rush_btn: Button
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
	if _logo_rect != null:
		_logo_rect.position.y = 8.0 + sin(_anim_timer * 1.8) * 2.0
	if _sprite_preview != null:
		_sprite_preview.pivot_offset = Vector2(22.0, 44.0)
		var breath: float = sin(_anim_timer * 3.0) * 0.03
		_sprite_preview.scale = Vector2(1.0, 1.0 + breath)


func _build_ui() -> void:
	# Full unobstructed 16-bit twilight vista of Geada Rubra + Fenda do Vestigio
	var bg_tex: TextureRect = TextureRect.new()
	bg_tex.texture = TITLE_BG
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	bg_tex.focus_mode = Control.FOCUS_NONE
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)

	# Subtle bottom vignette scrim only at the bottom so the dragon & sky rift glow vividly!
	var bot_scrim: ColorRect = ColorRect.new()
	bot_scrim.color = Color(0.03, 0.04, 0.09, 0.42)
	bot_scrim.position = Vector2(0.0, 128.0)
	bot_scrim.size = Vector2(480.0, 142.0)
	bot_scrim.focus_mode = Control.FOCUS_NONE
	bot_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_scrim)

	# Ornate 16-bit VAELARETH logo crest top-left
	_logo_rect = TextureRect.new()
	_logo_rect.texture = LOGO_TEX
	_logo_rect.position = Vector2(16.0, 8.0)
	_logo_rect.size = Vector2(228.0, 102.0)
	_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo_rect.focus_mode = Control.FOCUS_NONE
	_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo_rect)

	var subtitle: Label = Label.new()
	subtitle.text = (
		"DEMO VERTICAL SLICE — PROLOGO & ATO I"
		if GameManager.VERTICAL_SLICE_MODE
		else "VESTIGIO DO TERCEIRO DESPERTAR"
	)
	subtitle.position = Vector2(22.0, 106.0)
	UiStyleHelper.style_label(subtitle, 7, Color(0.68, 0.94, 1.0, 1.0), true)
	subtitle.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.14, 1.0))
	subtitle.add_theme_constant_override(&"outline_size", 3)
	add_child(subtitle)

	# Bottom-left sleek floating JRPG command list (NO bulky outer box!)
	var cmd_vbox: VBoxContainer = VBoxContainer.new()
	cmd_vbox.position = Vector2(20.0, 122.0)
	cmd_vbox.custom_minimum_size = Vector2(214.0, 128.0)
	cmd_vbox.add_theme_constant_override(&"separation", 3)
	add_child(cmd_vbox)

	var start_lbl: String = (
		"INICIAR DEMO — PROLOGO" if GameManager.VERTICAL_SLICE_MODE else "NOVO JOGO — PROLOGO"
	)
	_new_game_btn = _make_cmd(start_lbl, _on_new_game_pressed)
	_continue_btn = _make_cmd("CARREGAR (3 SLOTS)", _on_continue_pressed)
	_boss_rush_btn = _make_cmd("ARENA BOSS RUSH", _on_boss_rush_pressed)
	_boss_rush_btn.visible = not GameManager.VERTICAL_SLICE_MODE
	_style_btn = _make_cmd("ESTILO: ESPADACHIM", _on_cycle_style_pressed)
	_options_btn = _make_cmd("OPCOES", _on_options_pressed)
	_quit_btn = _make_cmd("SAIR", _on_quit_pressed)
	cmd_vbox.add_child(_new_game_btn)
	cmd_vbox.add_child(_continue_btn)
	cmd_vbox.add_child(_boss_rush_btn)
	cmd_vbox.add_child(_style_btn)
	cmd_vbox.add_child(_options_btn)
	cmd_vbox.add_child(_quit_btn)

	# Bottom-right sleek compact Hero Style Badge
	var hero_card: PanelContainer = PanelContainer.new()
	hero_card.position = Vector2(266.0, 162.0)
	hero_card.custom_minimum_size = Vector2(198.0, 82.0)
	hero_card.focus_mode = Control.FOCUS_NONE
	var card_sb: StyleBoxFlat = UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD_DIM)
	card_sb.bg_color = Color(0.05, 0.07, 0.14, 0.80)
	hero_card.add_theme_stylebox_override(&"panel", card_sb)
	add_child(hero_card)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 6)
	hero_card.add_child(hbox)

	var portrait: TextureRect = TextureRect.new()
	portrait.texture = PORTRAIT_KAELEN
	portrait.custom_minimum_size = Vector2(46.0, 46.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(portrait)

	_sprite_preview = TextureRect.new()
	_sprite_preview.texture = STYLE_SPRITES[0]
	_sprite_preview.custom_minimum_size = Vector2(42.0, 48.0)
	_sprite_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_sprite_preview)

	var info_v: VBoxContainer = VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.alignment = BoxContainer.ALIGNMENT_CENTER
	info_v.add_theme_constant_override(&"separation", 2)
	hbox.add_child(info_v)

	_style_name_lbl = Label.new()
	UiStyleHelper.style_label(_style_name_lbl, 7, UiStyleHelper.COL_GOLD, true)
	info_v.add_child(_style_name_lbl)

	_style_desc = Label.new()
	_style_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyleHelper.style_label(_style_desc, 7, UiStyleHelper.COL_TEXT)
	info_v.add_child(_style_desc)

	# Ultra-clean centered bottom footer
	var footer: Label = Label.new()
	footer.text = (
		"WASD: MOVER | J: COMBO/CARREGAR | F: PARRY | H: FRASCO | "
		+ "K: DASH | U/I: SKILLS | L: BM3 | TAB: GRIMORIO"
	)
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -13.0
	footer.offset_bottom = -2.0
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(footer, 6, Color(0.88, 0.93, 1.0, 0.90))
	footer.add_theme_color_override(&"font_outline_color", Color(0.03, 0.05, 0.10, 1.0))
	footer.add_theme_constant_override(&"outline_size", 2)
	add_child(footer)

	_options_panel = OptionsPanel.new()
	_options_panel.set_anchors_preset(Control.PRESET_CENTER)
	_options_panel.offset_left = -165.0
	_options_panel.offset_right = 165.0
	_options_panel.offset_top = -114.0
	_options_panel.offset_bottom = 114.0
	_options_panel.dismissed.connect(_on_options_dismissed)
	add_child(_options_panel)

	_prologue_modal = PrologueIntroModal.new()
	_prologue_modal.set_anchors_preset(Control.PRESET_CENTER)
	_prologue_modal.offset_left = -212.0
	_prologue_modal.offset_right = 212.0
	_prologue_modal.offset_top = -114.0
	_prologue_modal.offset_bottom = 114.0
	_prologue_modal.dismissed.connect(_on_prologue_dismissed)
	_prologue_modal.campaign_confirmed.connect(_on_campaign_confirmed)
	add_child(_prologue_modal)

	_save_slot_modal = SaveSlotModal.new()
	_save_slot_modal.set_anchors_preset(Control.PRESET_CENTER)
	_save_slot_modal.offset_left = -156.0
	_save_slot_modal.offset_right = 156.0
	_save_slot_modal.offset_top = -78.0
	_save_slot_modal.offset_bottom = 78.0
	_save_slot_modal.slot_chosen.connect(_on_save_slot_chosen)
	_save_slot_modal.dismissed.connect(_on_save_modal_dismissed)
	add_child(_save_slot_modal)

	_update_style_display()


func _make_cmd(label: String, callback: Callable) -> Button:
	var b: Button = Button.new()
	b.text = label
	UiStyleHelper.style_menu_command(b, 8)
	b.pressed.connect(callback)
	b.focus_entered.connect(_play_move)
	return b


func _refresh_buttons() -> void:
	var has_any: bool = (
		SaveManager.has_slot(0) or SaveManager.has_slot(1) or SaveManager.has_slot(2)
	)
	_continue_btn.disabled = not has_any
	var list: Array[Control] = [_new_game_btn, _continue_btn]
	if not GameManager.VERTICAL_SLICE_MODE:
		list.append(_boss_rush_btn)
	list.append(_style_btn)
	list.append(_options_btn)
	list.append(_quit_btn)
	_focus_guard.bind_vertical_cycle(list)


func _update_style_display() -> void:
	var st: BattleStyleData = STYLES[_style_idx]
	_style_btn.text = "ESTILO: < %s >" % st.display_name.to_upper()
	_style_name_lbl.text = st.display_name.to_upper()
	if _sprite_preview != null:
		_sprite_preview.texture = STYLE_SPRITES[_style_idx]
	var hp_val: int = st.stats.max_hp if st.stats != null else 100
	var dmg_val: int = st.stats.attack_damage if st.stats != null else 18
	var perk: String = "Combo Veloz"
	if st.style_id == "guerreiro_midreth":
		perk = "Golpe Pesado"
	elif st.style_id == "arcanista_forca":
		perk = "Rajada Astral"
	_style_desc.text = "HP %d | ATQ %d\n%s" % [hp_val, dmg_val, perk]


func _on_new_game_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_focus_guard.set_active(false)
	_prologue_modal.open_modal()


func _on_prologue_dismissed() -> void:
	_focus_guard.set_active(true)
	_new_game_btn.grab_focus.call_deferred()


func _on_campaign_confirmed(origin_traits: Array[String]) -> void:
	GameManager.start_new_game(STYLES[_style_idx].style_id, origin_traits)


func _on_continue_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_focus_guard.set_active(false)
	_save_slot_modal.open_modal(false)


func _on_save_slot_chosen(slot_idx: int) -> void:
	GameManager.continue_saved_game(slot_idx)


func _on_save_modal_dismissed() -> void:
	_focus_guard.set_active(true)
	_continue_btn.grab_focus.call_deferred()


func _on_boss_rush_pressed() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.selected_style_id = STYLES[_style_idx].style_id
	GameManager.start_boss_rush()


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
