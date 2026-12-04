extends CanvasLayer

const PORTRAIT_KAELEN: Texture2D = preload("res://src/assets/portraits/portrait_kaelen.png")
const PORTRAIT_ALDRIC: Texture2D = preload("res://src/assets/portraits/portrait_aldric.png")
const PORTRAIT_KRAVOK: Texture2D = preload("res://src/assets/portraits/portrait_kravok.png")
const PORTRAIT_CALDRIS: Texture2D = preload("res://src/assets/portraits/portrait_caldris.png")
const FRAME_PORTRAIT: Texture2D = preload("res://src/assets/sprites/hud_portrait_frame.png")
const ICON_HP: Texture2D = preload("res://src/assets/sprites/icon_hp.png")
const ICON_FORCE: Texture2D = preload("res://src/assets/sprites/icon_force.png")
const ICON_CORE: Texture2D = preload("res://src/assets/sprites/icon_core.png")
const DLG_TAIL: Texture2D = preload("res://src/assets/sprites/dialogue_tail.png")
const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_BLIP: AudioStream = preload("res://src/assets/sfx/sfx_type_blip.wav")

const TYPE_CPS: float = 52.0

var _hp_ghost_bar: ProgressBar
var _hp_bar: ProgressBar
var _hp_label: Label
var _energy_bar: ProgressBar
var _bm3_label: Label
var _score_label: Label
var _combo_label: Label
var _objective_label: Label
var _region_label: Label
var _gear_label: Label
var _level_label: Label
var _skill_labels: Array[Label] = []
var _flask_label: Label
var _minimap: TacticalMinimap
var _compass_label: Label
var _boss_box: PanelContainer
var _boss_name_label: Label
var _boss_ghost_bar: ProgressBar
var _boss_bar: ProgressBar
var _boss_poise_bar: ProgressBar
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween
var _low_hp_overlay: ColorRect
var _low_hp_active: bool = false
var _pulse_time: float = 0.0

var _obj_target: Vector2 = Vector2.ZERO
var _obj_has_target: bool = false

# Chained Echoes style parchment dialogue ribbon + speech tail + cutout portrait
var _dlg_root: Control
var _dlg_portrait: TextureRect
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_queue: Array[Dictionary] = []
var _dlg_index: int = 0
var _dlg_active: bool = false
var _dlg_full_text: String = ""
var _dlg_chars_shown: float = 0.0
var _dlg_blip_cd: float = 0.0
var _dlg_voice_pitch: float = 1.0
var _last_card_region: String = ""
var _dlg_choice_panel: PanelContainer
var _dlg_choice_vbox: VBoxContainer
var _dlg_choice_guard: UiFocusGuard
var _dlg_waiting_choice: bool = false
var _dlg_current_choices: Array[Dictionary] = []
var _portrait_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_ui()
	EventBus.player_health_changed.connect(_on_player_health_changed)
	EventBus.player_energy_changed.connect(_on_player_energy_changed)
	EventBus.bm3_state_changed.connect(_on_bm3_state_changed)
	EventBus.combo_updated.connect(_on_combo_updated)
	EventBus.score_changed.connect(_on_score_changed)
	EventBus.objective_updated.connect(_on_objective_updated)
	EventBus.objective_target_changed.connect(_on_objective_target_changed)
	EventBus.rune_word_learned.connect(_on_rune_word_learned)
	EventBus.save_notification_requested.connect(_on_save_notification)
	EventBus.boss_encounter_started.connect(_on_boss_started)
	EventBus.boss_health_changed.connect(_on_boss_health_changed)
	EventBus.boss_poise_changed.connect(_on_boss_poise_changed)
	EventBus.boss_phase_changed.connect(_on_boss_phase_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.dialogue_requested.connect(_on_dialogue_requested)
	EventBus.region_changed.connect(_on_region_changed)
	EventBus.weapon_upgraded.connect(_on_weapon_upgraded)
	EventBus.faction_changed.connect(_on_faction_changed)
	EventBus.banner_requested.connect(_show_banner)
	EventBus.player_xp_changed.connect(_on_player_xp_changed)
	EventBus.skills_equipped_changed.connect(_on_skills_equipped_changed)
	EventBus.skill_cooldown_updated.connect(_on_skill_cooldown_updated)
	EventBus.flask_changed.connect(_on_flask_changed)
	_refresh_gear_badge()
	_refresh_level_and_skills()
	_on_flask_changed(
		GameManager.progression.flask_charges, GameManager.progression.get_max_flask_charges()
	)
	var rid: String = GameManager.current_region_id
	var rname: String = (
		"Arena Boss Rush"
		if rid == "boss_rush"
		else str(CampaignRegistry.get_region(rid).get("name", "Geada Rubra"))
	)
	_on_region_changed(rid, rname)


func _process(delta: float) -> void:
	_pulse_time += delta
	if _low_hp_active and _low_hp_overlay != null:
		_low_hp_overlay.color.a = 0.10 + 0.08 * sin(_pulse_time * 6.5)

	# Smooth trailing damage ghost bars (CrossCode / modern 16-bit ARPG polish)
	if _hp_ghost_bar != null and _hp_bar != null:
		if _hp_ghost_bar.value > _hp_bar.value:
			_hp_ghost_bar.value = move_toward(_hp_ghost_bar.value, _hp_bar.value, 45.0 * delta)
		else:
			_hp_ghost_bar.value = _hp_bar.value

	if _boss_ghost_bar != null and _boss_bar != null:
		if _boss_ghost_bar.value > _boss_bar.value:
			_boss_ghost_bar.value = move_toward(_boss_ghost_bar.value, _boss_bar.value, 60.0 * delta)
		else:
			_boss_ghost_bar.value = _boss_bar.value

	_update_compass()

	if _dlg_active and _dlg_chars_shown < float(_dlg_full_text.length()):
		_dlg_chars_shown = minf(
			float(_dlg_full_text.length()), _dlg_chars_shown + TYPE_CPS * delta
		)
		_dlg_text.visible_characters = int(_dlg_chars_shown)
		_dlg_blip_cd -= delta
		if _dlg_blip_cd <= 0.0:
			_dlg_blip_cd = 0.065
			AudioManager.play_ui_sfx_pitched(SFX_BLIP, _dlg_voice_pitch)
		if int(_dlg_chars_shown) >= _dlg_full_text.length() and not _dlg_current_choices.is_empty():
			_show_dialogue_choices()


func _unhandled_input(event: InputEvent) -> void:
	if not _dlg_active or _dlg_waiting_choice:
		return
	var advance: bool = (
		event.is_action_pressed(&"interact")
		or event.is_action_pressed(&"ui_accept")
		or event.is_action_pressed(&"attack")
	)
	if advance:
		if int(_dlg_chars_shown) < _dlg_full_text.length():
			_dlg_chars_shown = float(_dlg_full_text.length())
			_dlg_text.visible_characters = -1
			if not _dlg_current_choices.is_empty():
				_show_dialogue_choices()
		else:
			_advance_dialogue()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_low_hp_overlay = ColorRect.new()
	_low_hp_overlay.color = Color(0.85, 0.12, 0.18, 0.0)
	_low_hp_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_overlay.focus_mode = Control.FOCUS_NONE
	_low_hp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_low_hp_overlay)

	# Ultra-refined CrossCode / Chained Echoes Top-Left HUD
	var hud_left: Control = Control.new()
	hud_left.position = Vector2(6.0, 6.0)
	hud_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_left)

	# Sleek beveled dark bar attached directly to the octagonal portrait frame
	var strip_bg: PanelContainer = PanelContainer.new()
	strip_bg.position = Vector2(30.0, 3.0)
	strip_bg.custom_minimum_size = Vector2(126.0, 27.0)
	strip_bg.focus_mode = Control.FOCUS_NONE
	strip_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip_sb: StyleBoxFlat = StyleBoxFlat.new()
	strip_sb.bg_color = Color(0.05, 0.07, 0.13, 0.84)
	strip_sb.border_color = UiStyleHelper.COL_GOLD_DIM
	strip_sb.set_border_width_all(1)
	strip_sb.border_width_top = 2
	strip_sb.content_margin_left = 8.0
	strip_sb.content_margin_right = 6.0
	strip_sb.content_margin_top = 2.0
	strip_sb.content_margin_bottom = 3.0
	strip_bg.add_theme_stylebox_override(&"panel", strip_sb)
	hud_left.add_child(strip_bg)

	var bars_v: VBoxContainer = VBoxContainer.new()
	bars_v.add_theme_constant_override(&"separation", 2)
	strip_bg.add_child(bars_v)

	# Top stats line: [Heart] 100/100   [Gold Shard] 0
	var num_row: HBoxContainer = HBoxContainer.new()
	num_row.add_theme_constant_override(&"separation", 3)
	bars_v.add_child(num_row)

	num_row.add_child(_make_icon(ICON_HP))
	_hp_label = Label.new()
	_hp_label.text = "100/100"
	UiStyleHelper.style_label(_hp_label, 7, UiStyleHelper.COL_TEXT, true)
	num_row.add_child(_hp_label)

	var sp1: Control = Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_row.add_child(sp1)

	num_row.add_child(_make_icon(ICON_CORE))
	_score_label = Label.new()
	_score_label.text = "0"
	UiStyleHelper.style_label(_score_label, 7, UiStyleHelper.COL_GOLD, true)
	num_row.add_child(_score_label)

	# Layered HP bar (trailing white/gold ghost bar underneath vibrant HP bar)
	var hp_stack: Control = Control.new()
	hp_stack.custom_minimum_size = Vector2(110.0, 5.0)
	hp_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars_v.add_child(hp_stack)

	_hp_ghost_bar = _make_bar(Color(1.0, 0.88, 0.45, 0.95), 100.0, 5.0, true)
	_hp_ghost_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_stack.add_child(_hp_ghost_bar)

	_hp_bar = _make_bar(Color(0.26, 0.88, 0.46, 1.0), 100.0, 5.0, false)
	_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_stack.add_child(_hp_bar)

	# Force / BM3 bar with diamond icon
	var force_row: HBoxContainer = HBoxContainer.new()
	force_row.add_theme_constant_override(&"separation", 3)
	bars_v.add_child(force_row)
	force_row.add_child(_make_icon(ICON_FORCE))

	_energy_bar = _make_bar(Color(0.28, 0.84, 1.0, 1.0), 100.0, 4.0, true)
	_energy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy_bar.value = 40.0
	force_row.add_child(_energy_bar)

	# Ornate octagonal portrait frame + Kaelen bust
	var frame_rect: TextureRect = TextureRect.new()
	frame_rect.texture = FRAME_PORTRAIT
	frame_rect.position = Vector2(0.0, 0.0)
	frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_left.add_child(frame_rect)

	var thumb: TextureRect = TextureRect.new()
	thumb.texture = PORTRAIT_KAELEN
	thumb.position = Vector2(2.0, 2.0)
	thumb.scale = Vector2(0.47, 0.47)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_left.add_child(thumb)

	_bm3_label = Label.new()
	_bm3_label.position = Vector2(92.0, 35.0)
	_bm3_label.text = ""
	UiStyleHelper.style_label(_bm3_label, 7, UiStyleHelper.COL_GOLD, true)
	_bm3_label.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_bm3_label.add_theme_constant_override(&"outline_size", 2)
	hud_left.add_child(_bm3_label)

	var gear_pill: PanelContainer = PanelContainer.new()
	gear_pill.position = Vector2(2.0, 35.0)
	gear_pill.focus_mode = Control.FOCUS_NONE
	gear_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gear_sb: StyleBoxFlat = StyleBoxFlat.new()
	gear_sb.bg_color = Color(0.05, 0.07, 0.13, 0.88)
	gear_sb.border_color = UiStyleHelper.COL_GOLD_DIM
	gear_sb.set_border_width_all(1)
	gear_sb.content_margin_left = 4.0
	gear_sb.content_margin_right = 4.0
	gear_sb.content_margin_top = 1.0
	gear_sb.content_margin_bottom = 1.0
	gear_pill.add_theme_stylebox_override(&"panel", gear_sb)
	hud_left.add_child(gear_pill)

	_gear_label = Label.new()
	_gear_label.text = "OSMIUM"
	UiStyleHelper.style_label(_gear_label, 6, Color(0.75, 0.94, 1.0, 1.0), true)
	gear_pill.add_child(_gear_label)

	var lv_pill: PanelContainer = PanelContainer.new()
	lv_pill.position = Vector2(2.0, 49.0)
	lv_pill.focus_mode = Control.FOCUS_NONE
	lv_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv_pill.add_theme_stylebox_override(&"panel", gear_sb.duplicate() as StyleBoxFlat)
	hud_left.add_child(lv_pill)

	_level_label = Label.new()
	_level_label.text = "NV 1 | SP 1 | [TAB]"
	UiStyleHelper.style_label(_level_label, 6, UiStyleHelper.COL_GOLD, true)
	lv_pill.add_child(_level_label)

	var skill_row: HBoxContainer = HBoxContainer.new()
	skill_row.position = Vector2(6.0, 248.0)
	skill_row.add_theme_constant_override(&"separation", 4)
	skill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(skill_row)
	for s_i: int in range(2):
		var sp: PanelContainer = PanelContainer.new()
		sp.focus_mode = Control.FOCUS_NONE
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.add_theme_stylebox_override(&"panel", gear_sb.duplicate() as StyleBoxFlat)
		skill_row.add_child(sp)
		var sl: Label = Label.new()
		sl.text = "[U] ---" if s_i == 0 else "[I] ---"
		UiStyleHelper.style_label(sl, 6, Color(0.55, 0.94, 1.0, 1.0), true)
		sp.add_child(sl)
		_skill_labels.append(sl)

	var flask_pill: PanelContainer = PanelContainer.new()
	flask_pill.focus_mode = Control.FOCUS_NONE
	flask_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flask_pill.add_theme_stylebox_override(&"panel", gear_sb.duplicate() as StyleBoxFlat)
	skill_row.add_child(flask_pill)
	_flask_label = Label.new()
	_flask_label.text = "[H] 3/3"
	UiStyleHelper.style_label(_flask_label, 6, Color(0.42, 0.98, 0.64, 1.0), true)
	flask_pill.add_child(_flask_label)

	var parry_pill: PanelContainer = PanelContainer.new()
	parry_pill.focus_mode = Control.FOCUS_NONE
	parry_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parry_pill.add_theme_stylebox_override(&"panel", gear_sb.duplicate() as StyleBoxFlat)
	skill_row.add_child(parry_pill)
	var parry_lbl: Label = Label.new()
	parry_lbl.text = "[F] PARRY"
	UiStyleHelper.style_label(parry_lbl, 6, UiStyleHelper.COL_GOLD, true)
	parry_pill.add_child(parry_lbl)

	_minimap = TacticalMinimap.new()
	_minimap.position = Vector2(400.0, 214.0)
	add_child(_minimap)

	_combo_label = Label.new()
	_combo_label.position = Vector2(10.0, 68.0)
	_combo_label.visible = false
	UiStyleHelper.style_label(_combo_label, 9, UiStyleHelper.COL_GOLD, true)
	_combo_label.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.14, 1.0))
	_combo_label.add_theme_constant_override(&"outline_size", 3)
	add_child(_combo_label)

	# Slim top-right objective strip
	var obj_panel: PanelContainer = PanelContainer.new()
	obj_panel.position = Vector2(298.0, 6.0)
	obj_panel.custom_minimum_size = Vector2(176.0, 28.0)
	obj_panel.focus_mode = Control.FOCUS_NONE
	obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var obj_sb: StyleBoxFlat = StyleBoxFlat.new()
	obj_sb.bg_color = Color(0.05, 0.07, 0.13, 0.88)
	obj_sb.border_color = UiStyleHelper.COL_GOLD_DIM
	obj_sb.set_border_width_all(1)
	obj_sb.border_width_top = 2
	obj_sb.content_margin_left = 6.0
	obj_sb.content_margin_right = 6.0
	obj_sb.content_margin_top = 3.0
	obj_sb.content_margin_bottom = 3.0
	obj_panel.add_theme_stylebox_override(&"panel", obj_sb)
	add_child(obj_panel)

	var obj_v: VBoxContainer = VBoxContainer.new()
	obj_v.add_theme_constant_override(&"separation", 2)
	obj_panel.add_child(obj_v)

	var obj_hdr_row: HBoxContainer = HBoxContainer.new()
	obj_v.add_child(obj_hdr_row)

	_region_label = Label.new()
	_region_label.text = "GEADA RUBRA"
	UiStyleHelper.style_label(_region_label, 7, UiStyleHelper.COL_GOLD, true)
	obj_hdr_row.add_child(_region_label)

	var sp2: Control = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_hdr_row.add_child(sp2)

	_compass_label = Label.new()
	_compass_label.text = ""
	UiStyleHelper.style_label(_compass_label, 7, Color(0.55, 0.94, 1.0, 1.0), true)
	obj_hdr_row.add_child(_compass_label)

	_objective_label = Label.new()
	_objective_label.text = "Fale com Sabio Aldric."
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyleHelper.style_label(_objective_label, 7, Color(0.95, 0.97, 1.0, 0.98))
	obj_v.add_child(_objective_label)

	# Sleek bottom-center Boss HP Bar with trailing ghost drain
	_boss_box = PanelContainer.new()
	_boss_box.position = Vector2(105.0, 234.0)
	_boss_box.custom_minimum_size = Vector2(270.0, 26.0)
	_boss_box.focus_mode = Control.FOCUS_NONE
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	var boss_sb: StyleBoxFlat = StyleBoxFlat.new()
	boss_sb.bg_color = Color(0.05, 0.07, 0.13, 0.88)
	boss_sb.border_color = Color(0.48, 0.88, 1.0, 0.95)
	boss_sb.set_border_width_all(1)
	boss_sb.border_width_top = 2
	boss_sb.content_margin_left = 8.0
	boss_sb.content_margin_right = 8.0
	boss_sb.content_margin_top = 3.0
	boss_sb.content_margin_bottom = 4.0
	_boss_box.add_theme_stylebox_override(&"panel", boss_sb)
	add_child(_boss_box)

	var boss_v: VBoxContainer = VBoxContainer.new()
	boss_v.add_theme_constant_override(&"separation", 2)
	_boss_box.add_child(boss_v)

	_boss_name_label = Label.new()
	_boss_name_label.text = "KRAVOK-VEYR"
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_boss_name_label, 8, Color(0.75, 0.96, 1.0, 1.0), true)
	boss_v.add_child(_boss_name_label)

	var boss_stack: Control = Control.new()
	boss_stack.custom_minimum_size = Vector2(252.0, 6.0)
	boss_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_v.add_child(boss_stack)

	_boss_ghost_bar = _make_bar(Color(1.0, 0.84, 0.36, 0.95), 220.0, 6.0, true)
	_boss_ghost_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_stack.add_child(_boss_ghost_bar)

	_boss_bar = _make_bar(Color(0.28, 0.78, 0.98, 1.0), 220.0, 6.0, false)
	_boss_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_stack.add_child(_boss_bar)

	_boss_poise_bar = _make_bar(Color(1.0, 0.84, 0.28, 1.0), 100.0, 3.0, true)
	_boss_poise_bar.custom_minimum_size = Vector2(252.0, 3.0)
	_boss_poise_bar.value = 0.0
	boss_v.add_child(_boss_poise_bar)

	# Center notification banner
	_banner_panel = PanelContainer.new()
	_banner_panel.position = Vector2(95.0, 52.0)
	_banner_panel.custom_minimum_size = Vector2(290.0, 34.0)
	_banner_panel.focus_mode = Control.FOCUS_NONE
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.visible = false
	_banner_panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(_banner_panel)

	var ban_v: VBoxContainer = VBoxContainer.new()
	ban_v.add_theme_constant_override(&"separation", 1)
	_banner_panel.add_child(ban_v)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_banner_title, 8, UiStyleHelper.COL_GOLD, true)
	ban_v.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_banner_sub, 6, UiStyleHelper.COL_TEXT)
	ban_v.add_child(_banner_sub)

	# Chained Echoes style parchment dialogue ribbon + speech tail + cutout bust!
	_dlg_root = Control.new()
	_dlg_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dlg_root.visible = false
	_dlg_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dlg_root)

	var ribbon: PanelContainer = PanelContainer.new()
	ribbon.position = Vector2(86.0, 202.0)
	ribbon.custom_minimum_size = Vector2(374.0, 54.0)
	ribbon.focus_mode = Control.FOCUS_NONE
	var parch_sb: StyleBoxFlat = StyleBoxFlat.new()
	parch_sb.bg_color = Color(0.95, 0.92, 0.86, 0.98)
	parch_sb.border_color = Color(0.24, 0.16, 0.13, 1.0)
	parch_sb.set_border_width_all(2)
	parch_sb.content_margin_left = 10.0
	parch_sb.content_margin_right = 10.0
	parch_sb.content_margin_top = 6.0
	parch_sb.content_margin_bottom = 5.0
	ribbon.add_theme_stylebox_override(&"panel", parch_sb)
	_dlg_root.add_child(ribbon)

	var tail_rect: TextureRect = TextureRect.new()
	tail_rect.texture = DLG_TAIL
	tail_rect.position = Vector2(76.0, 238.0)
	tail_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_root.add_child(tail_rect)

	var dlg_v: VBoxContainer = VBoxContainer.new()
	dlg_v.add_theme_constant_override(&"separation", 2)
	ribbon.add_child(dlg_v)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiStyleHelper.style_label(_dlg_text, 9, Color(0.14, 0.10, 0.09, 1.0))
	dlg_v.add_child(_dlg_text)

	var dlg_prompt: Label = Label.new()
	dlg_prompt.text = "[E / ESPACO] >"
	dlg_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyleHelper.style_label(dlg_prompt, 6, Color(0.48, 0.28, 0.16, 1.0), true)
	dlg_v.add_child(dlg_prompt)

	var name_tab: PanelContainer = PanelContainer.new()
	name_tab.position = Vector2(96.0, 190.0)
	name_tab.focus_mode = Control.FOCUS_NONE
	var tab_sb: StyleBoxFlat = StyleBoxFlat.new()
	tab_sb.bg_color = Color(0.13, 0.10, 0.15, 0.98)
	tab_sb.border_color = UiStyleHelper.COL_GOLD
	tab_sb.set_border_width_all(1)
	tab_sb.content_margin_left = 6.0
	tab_sb.content_margin_right = 6.0
	tab_sb.content_margin_top = 1.0
	tab_sb.content_margin_bottom = 1.0
	name_tab.add_theme_stylebox_override(&"panel", tab_sb)
	_dlg_root.add_child(name_tab)

	_dlg_speaker = Label.new()
	UiStyleHelper.style_label(_dlg_speaker, 7, UiStyleHelper.COL_GOLD, true)
	name_tab.add_child(_dlg_speaker)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.position = Vector2(14.0, 192.0)
	_dlg_portrait.custom_minimum_size = Vector2(68.0, 68.0)
	_dlg_portrait.size = Vector2(68.0, 68.0)
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_root.add_child(_dlg_portrait)

	_dlg_choice_guard = UiFocusGuard.new()
	add_child(_dlg_choice_guard)
	_dlg_choice_guard.set_active(false)

	_dlg_choice_panel = PanelContainer.new()
	_dlg_choice_panel.position = Vector2(88.0, 68.0)
	_dlg_choice_panel.custom_minimum_size = Vector2(372.0, 40.0)
	_dlg_choice_panel.visible = false
	_dlg_choice_panel.focus_mode = Control.FOCUS_NONE
	_dlg_choice_panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	_dlg_root.add_child(_dlg_choice_panel)

	_dlg_choice_vbox = VBoxContainer.new()
	_dlg_choice_vbox.add_theme_constant_override(&"separation", 4)
	_dlg_choice_panel.add_child(_dlg_choice_vbox)


func _make_icon(tex: Texture2D) -> TextureRect:
	var tr: TextureRect = TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(8.0, 8.0)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _update_compass() -> void:
	if not _obj_has_target or _compass_label == null:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group(&"player")
	if players.is_empty() or not (players[0] is Node2D):
		return
	var p_pos: Vector2 = (players[0] as Node2D).global_position
	var diff: Vector2 = _obj_target - p_pos
	var dist_m: int = int(roundf(diff.length() / 16.0))
	if dist_m <= 3:
		_compass_label.text = "[PERTO]"
		return
	var arrow: String = _vec_to_compass(diff)
	_compass_label.text = "%s %dm" % [arrow, dist_m]


func _vec_to_compass(v: Vector2) -> String:
	var ang: float = rad_to_deg(v.angle())
	if ang >= -135.0 and ang < -45.0:
		return "N ^"
	if ang >= -45.0 and ang < 45.0:
		return "L >"
	if ang >= 45.0 and ang < 135.0:
		return "S v"
	return "O <"


func _make_bar(
	fill_col: Color, max_val: float, height: float = 5.0, draw_bg: bool = true
) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = max_val
	bar.value = max_val
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, height)
	bar.focus_mode = Control.FOCUS_NONE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.03, 0.05, 0.09, 0.95) if draw_bg else Color(0.0, 0.0, 0.0, 0.0)
	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = fill_col
	bar.add_theme_stylebox_override(&"background", bg_sb)
	bar.add_theme_stylebox_override(&"fill", fill_sb)
	return bar


func _show_banner(title_text: String, sub_text: String, duration: float = 2.8) -> void:
	_banner_title.text = title_text
	_banner_sub.text = sub_text
	_banner_panel.visible = true
	_banner_panel.modulate.a = 0.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 0.2)
	_banner_tween.tween_interval(duration)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 0.0, 0.35)
	_banner_tween.tween_callback(_hide_banner)


func _hide_banner() -> void:
	_banner_panel.visible = false


func _on_player_health_changed(current: int, max_hp: int) -> void:
	_hp_bar.max_value = float(max_hp)
	_hp_ghost_bar.max_value = float(max_hp)
	_hp_bar.value = float(current)
	_hp_label.text = "%d/%d" % [current, max_hp]
	var ratio: float = float(current) / float(maxi(1, max_hp))
	_low_hp_active = current > 0 and ratio <= 0.32
	if not _low_hp_active and _low_hp_overlay != null:
		_low_hp_overlay.color.a = 0.0


func _on_player_energy_changed(current: float, max_energy: float) -> void:
	_energy_bar.max_value = max_energy
	_energy_bar.value = current
	if current >= max_energy:
		_bm3_label.text = "[L/Q] 3o DESPERTAR!"
	elif not _bm3_label.text.begins_with("BM3"):
		_bm3_label.text = ""


func _on_bm3_state_changed(active: bool, time_left: float, _duration: float) -> void:
	if active:
		_bm3_label.text = "BM3 %.1fs" % time_left
	else:
		_bm3_label.text = ""


func _on_combo_updated(hits: int, _timer_ratio: float) -> void:
	if hits >= 2:
		_combo_label.text = "%d HIT COMBO!" % hits
		_combo_label.visible = true
	else:
		_combo_label.visible = false


func _on_score_changed(new_score: int) -> void:
	_score_label.text = "%d" % new_score


func _on_objective_updated(text: String) -> void:
	_objective_label.text = text


func _on_objective_target_changed(world_pos: Vector2, active: bool) -> void:
	_obj_target = world_pos
	_obj_has_target = active
	if not active and _compass_label != null:
		_compass_label.text = ""


func _on_rune_word_learned(word_title: String, word_subtitle: String) -> void:
	_show_banner("PALAVRA RUNICA: " + word_title, word_subtitle, 3.6)


func _on_save_notification(message: String) -> void:
	_show_banner("CHECKPOINT DA TORRE", message, 2.2)


func _on_boss_started(boss_name: String, max_hp: int) -> void:
	_boss_name_label.text = boss_name.to_upper()
	_boss_bar.max_value = float(max_hp)
	_boss_ghost_bar.max_value = float(max_hp)
	_boss_bar.value = float(max_hp)
	_boss_ghost_bar.value = float(max_hp)
	_boss_box.visible = true


func _on_boss_health_changed(current: int, max_hp: int) -> void:
	_boss_bar.max_value = float(max_hp)
	_boss_ghost_bar.max_value = float(max_hp)
	_boss_bar.value = float(current)


func _on_boss_poise_changed(current: float, max_p: float, is_staggered: bool) -> void:
	if _boss_poise_bar == null:
		return
	_boss_poise_bar.max_value = maxf(0.1, max_p)
	_boss_poise_bar.value = clampf(current, 0.0, max_p)
	_boss_poise_bar.modulate = (
		Color(1.0, 0.45, 0.30, 1.0) if is_staggered else Color(1.0, 0.92, 0.44, 1.0)
	)


func _on_boss_phase_changed(phase_num: int, subtitle: String) -> void:
	_boss_name_label.text = subtitle
	_show_banner(
		"FASE %d — %s" % [phase_num, subtitle],
		"Mantenha a guarda e use o 3o Despertar!",
		2.8
	)


func _on_boss_defeated(boss_name: String) -> void:
	_boss_box.visible = false
	_show_banner(
		"%s DERROTADO!" % boss_name.to_upper(),
		"A energia do Nucleo se estabiliza na arena.",
		3.6
	)


func _on_region_changed(region_id: String, region_name: String) -> void:
	if _region_label != null:
		var ng: String = " [NG+%d]" % GameManager.ng_plus_cycle if GameManager.ng_plus_cycle > 0 else ""
		_region_label.text = region_name.to_upper() + ng
	if region_id != _last_card_region and not region_id.is_empty():
		_last_card_region = region_id
		var sub: String = "Desafio dos 5 Chefes — Ranking S / A / B"
		if region_id != "boss_rush":
			var reg: Dictionary = CampaignRegistry.get_region(region_id)
			sub = str(reg.get("subtitle", ""))
		if not sub.is_empty():
			_show_banner(region_name.to_upper(), sub, 2.4)


func _on_flask_changed(charges: int, max_charges: int) -> void:
	if _flask_label != null:
		_flask_label.text = "[H] %d/%d" % [charges, max_charges]
		_flask_label.modulate = (
			Color(0.42, 0.98, 0.64, 1.0) if charges > 0 else Color(0.75, 0.42, 0.42, 0.9)
		)


func _on_weapon_upgraded(_tier_idx: int, tier_name: String) -> void:
	_refresh_gear_badge()
	_show_banner("FORJA CONCLUIDA: " + tier_name.to_upper(), "Lamina de Kaelen fortalecida!", 2.8)


func _on_faction_changed(faction_id: String) -> void:
	_refresh_gear_badge()
	var info: Dictionary = CampaignRegistry.get_faction_info(faction_id)
	_show_banner(
		"ALIANCA: " + str(info.get("name", "")).to_upper(),
		str(info.get("bm3_perk", "")),
		3.8
	)


func _refresh_gear_badge() -> void:
	if _gear_label == null:
		return
	var tier: Dictionary = CampaignRegistry.get_weapon_tier(GameManager.weapon_tier)
	var t_name: String = str(tier.get("name", "Osmium")).to_upper()
	var fac: Dictionary = CampaignRegistry.get_faction_info(GameManager.faction_id)
	var f_short: String = str(fac.get("short", ""))
	if f_short.is_empty():
		_gear_label.text = t_name
	else:
		_gear_label.text = "%s | %s" % [t_name, f_short]


func _resolve_portrait(p_key: String) -> Texture2D:
	if p_key == "aldric":
		return PORTRAIT_ALDRIC
	if p_key == "kravok":
		return PORTRAIT_KRAVOK
	if p_key == "caldris":
		return PORTRAIT_CALDRIS
	if p_key == "kaelen":
		return PORTRAIT_KAELEN
	if _portrait_cache.has(p_key):
		return _portrait_cache[p_key] as Texture2D
	var path: String = "res://src/assets/portraits/portrait_%s.png" % p_key
	if ResourceLoader.exists(path):
		var loaded: Texture2D = load(path) as Texture2D
		if loaded != null:
			_portrait_cache[p_key] = loaded
			return loaded
	return PORTRAIT_KAELEN


func _on_dialogue_requested(entries: Array[Dictionary]) -> void:
	if entries.is_empty():
		return
	_dlg_queue = entries
	_dlg_index = 0
	_dlg_active = true
	_dlg_waiting_choice = false
	_dlg_choice_panel.visible = false
	_dlg_choice_guard.set_active(false)
	_dlg_root.visible = true
	if _minimap != null:
		_minimap.visible = false
	GameManager.set_state(GameManager.GameState.DIALOGUE)
	_render_dialogue_entry()


func _render_dialogue_entry() -> void:
	var item: Dictionary = _dlg_queue[_dlg_index]
	_dlg_speaker.text = str(item.get("speaker", "???"))
	_dlg_full_text = str(item.get("text", ""))
	_dlg_text.text = _dlg_full_text
	_dlg_chars_shown = 0.0
	_dlg_text.visible_characters = 0
	_dlg_waiting_choice = false
	_dlg_choice_panel.visible = false
	_dlg_choice_guard.set_active(false)
	_dlg_current_choices = []
	var raw_choices: Variant = item.get("choices", [])
	if raw_choices is Array:
		for ch: Variant in (raw_choices as Array):
			if ch is Dictionary:
				_dlg_current_choices.append(ch as Dictionary)
	var p_key: String = str(item.get("portrait", "kaelen"))
	_dlg_portrait.texture = _resolve_portrait(p_key)
	_dlg_voice_pitch = _resolve_voice_pitch(p_key)


func _resolve_voice_pitch(p_key: String) -> float:
	if p_key == "kravok" or p_key == "solvyrn" or p_key == "valkharon" or p_key == "golem":
		return 0.58
	if p_key == "varek" or p_key == "caldris" or p_key == "vaelor":
		return 0.78
	if p_key == "aldric":
		return 0.86
	if p_key == "elara" or p_key == "lyra":
		return 1.18
	if p_key == "vesper" or p_key == "kora":
		return 1.28
	return 1.02


func _show_dialogue_choices() -> void:
	if _dlg_waiting_choice or _dlg_current_choices.is_empty():
		return
	_dlg_waiting_choice = true
	for child: Node in _dlg_choice_vbox.get_children():
		child.queue_free()
	var btns: Array[Control] = []
	for ch: Dictionary in _dlg_current_choices:
		var cid: String = str(ch.get("id", ""))
		var lbl: String = str(ch.get("label", "Escolher"))
		var req_tr: String = str(ch.get("req_trait", ""))
		var b: Button = Button.new()
		if not req_tr.is_empty():
			var tr_tag: String = TraitRegistry.get_trait_tag(req_tr)
			if GameManager.progression.has_trait(req_tr):
				b.text = "[TRACO: %s] %s" % [tr_tag, lbl]
				b.modulate = Color(0.62, 0.98, 1.0, 1.0)
			else:
				b.text = "[BLOQUEADO — Requer %s] %s" % [tr_tag, lbl]
				b.disabled = true
		else:
			b.text = lbl
		UiStyleHelper.style_button(b, 7)
		b.pressed.connect(_on_choice_picked.bind(cid))
		b.focus_entered.connect(_play_choice_move)
		_dlg_choice_vbox.add_child(b)
		btns.append(b)
	_dlg_choice_panel.visible = true
	_dlg_choice_guard.bind_vertical_cycle(btns)
	_dlg_choice_guard.set_active(true)
	_dlg_choice_guard.focus_first_deferred()


func _on_choice_picked(choice_id: String) -> void:
	for ch: Dictionary in _dlg_current_choices:
		if str(ch.get("id", "")) == choice_id:
			_apply_choice_effects(ch)
			break
	_dlg_waiting_choice = false
	_dlg_choice_panel.visible = false
	_dlg_choice_guard.set_active(false)
	_dlg_current_choices = []
	EventBus.dialogue_choice_selected.emit(choice_id)
	_advance_dialogue()


func _apply_choice_effects(ch: Dictionary) -> void:
	var raw_aff: Variant = ch.get("affinity", {})
	if raw_aff is Dictionary and not (raw_aff as Dictionary).is_empty():
		var aff: Dictionary = raw_aff as Dictionary
		GameManager.progression.add_affinity(str(aff.get("char", "")), int(aff.get("val", 0)))
	var xp_val: int = int(ch.get("xp", 0))
	if xp_val > 0:
		GameManager.progression.add_xp(xp_val, GameManager.story_flags)
	var core_val: int = int(ch.get("core", 0))
	if core_val > 0:
		EventBus.score_changed.emit(GameManager.score + core_val)
	var sf: String = str(ch.get("set_flag", ""))
	if not sf.is_empty():
		GameManager.set_flag(sf, true)
	var ut: String = str(ch.get("unlock_trait", ""))
	if not ut.is_empty():
		GameManager.progression.unlock_trait(ut)


func _refresh_level_and_skills() -> void:
	var prog: PlayerProgression = GameManager.progression
	_on_player_xp_changed(prog.xp, prog.xp_for_next_level(), prog.level, prog.skill_points)
	_on_skills_equipped_changed(
		prog.equipped_active_skills[0], prog.equipped_active_skills[1]
	)


func _on_player_xp_changed(_xp: int, _xp_next: int, level: int, sp: int) -> void:
	if _level_label != null:
		var sp_tag: String = "SP %d!" % sp if sp > 0 else "TAB"
		_level_label.text = "NV %d | %s" % [level, sp_tag]


func _on_skills_equipped_changed(slot1_id: String, slot2_id: String) -> void:
	var ids: Array[String] = [slot1_id, slot2_id]
	var keys: Array[String] = ["U", "I"]
	for i: int in range(mini(2, _skill_labels.size())):
		var sid: String = ids[i]
		var short_n: String = (
			str(SkillRegistry.get_skill(sid).get("short", "---")) if not sid.is_empty() else "---"
		)
		_skill_labels[i].text = "[%s] %s" % [keys[i], short_n]
		_skill_labels[i].modulate = Color(0.55, 0.96, 1.0, 1.0)


func _on_skill_cooldown_updated(slot_idx: int, remaining: float, _total: float) -> void:
	if slot_idx < 0 or slot_idx >= _skill_labels.size():
		return
	var sid: String = GameManager.progression.equipped_active_skills[slot_idx]
	var short_n: String = (
		str(SkillRegistry.get_skill(sid).get("short", "---")) if not sid.is_empty() else "---"
	)
	var key_n: String = "U" if slot_idx == 0 else "I"
	if remaining > 0.05:
		_skill_labels[slot_idx].text = "[%s] %.1fs" % [key_n, remaining]
		_skill_labels[slot_idx].modulate = Color(0.56, 0.62, 0.72, 0.85)
	else:
		_skill_labels[slot_idx].text = "[%s] %s" % [key_n, short_n]
		_skill_labels[slot_idx].modulate = Color(0.55, 0.96, 1.0, 1.0)


func _play_choice_move() -> void:
	if _dlg_waiting_choice:
		EventBus.ui_sfx_requested.emit(SFX_MOVE)


func _advance_dialogue() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_dlg_index += 1
	if _dlg_index >= _dlg_queue.size():
		_dlg_active = false
		_dlg_waiting_choice = false
		_dlg_choice_panel.visible = false
		_dlg_choice_guard.set_active(false)
		_dlg_root.visible = false
		if _minimap != null:
			_minimap.visible = true
		GameManager.set_state(GameManager.GameState.PLAYING)
		EventBus.dialogue_finished.emit()
	else:
		_render_dialogue_entry()
