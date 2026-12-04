extends CanvasLayer

const PORTRAIT_KAELEN: Texture2D = preload("res://src/assets/portraits/portrait_kaelen.png")
const PORTRAIT_ALDRIC: Texture2D = preload("res://src/assets/portraits/portrait_aldric.png")
const PORTRAIT_KRAVOK: Texture2D = preload("res://src/assets/portraits/portrait_kravok.png")
const PORTRAIT_CALDRIS: Texture2D = preload("res://src/assets/portraits/portrait_caldris.png")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_BLIP: AudioStream = preload("res://src/assets/sfx/sfx_type_blip.wav")

const TYPE_CPS: float = 48.0

var _hp_bar: ProgressBar
var _hp_label: Label
var _energy_bar: ProgressBar
var _bm3_label: Label
var _score_label: Label
var _combo_label: Label
var _objective_label: Label
var _compass_label: Label
var _boss_box: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween
var _low_hp_overlay: ColorRect
var _low_hp_active: bool = false
var _pulse_time: float = 0.0

var _obj_target: Vector2 = Vector2.ZERO
var _obj_has_target: bool = false

# Dialogue box with typewriter
var _dlg_panel: PanelContainer
var _dlg_portrait: TextureRect
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_queue: Array[Dictionary] = []
var _dlg_index: int = 0
var _dlg_active: bool = false
var _dlg_full_text: String = ""
var _dlg_chars_shown: float = 0.0
var _dlg_blip_cd: float = 0.0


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
	EventBus.boss_phase_changed.connect(_on_boss_phase_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.dialogue_requested.connect(_on_dialogue_requested)


func _process(delta: float) -> void:
	_pulse_time += delta
	if _low_hp_active and _low_hp_overlay != null:
		_low_hp_overlay.color.a = 0.10 + 0.08 * sin(_pulse_time * 6.5)

	_update_compass()

	if _dlg_active and _dlg_chars_shown < float(_dlg_full_text.length()):
		_dlg_chars_shown = minf(
			float(_dlg_full_text.length()), _dlg_chars_shown + TYPE_CPS * delta
		)
		_dlg_text.visible_characters = int(_dlg_chars_shown)
		_dlg_blip_cd -= delta
		if _dlg_blip_cd <= 0.0:
			_dlg_blip_cd = 0.065
			EventBus.ui_sfx_requested.emit(SFX_BLIP)


func _unhandled_input(event: InputEvent) -> void:
	if not _dlg_active:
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
		else:
			_advance_dialogue()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# Low HP crimson screen border pulse
	_low_hp_overlay = ColorRect.new()
	_low_hp_overlay.color = Color(0.85, 0.12, 0.18, 0.0)
	_low_hp_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_overlay.focus_mode = Control.FOCUS_NONE
	_low_hp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_low_hp_overlay)

	# Top-left status card
	var status_panel: PanelContainer = PanelContainer.new()
	status_panel.position = Vector2(6.0, 6.0)
	status_panel.custom_minimum_size = Vector2(162.0, 44.0)
	status_panel.focus_mode = Control.FOCUS_NONE
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_theme_stylebox_override(&"panel", UiStyleHelper.make_panel_style())
	add_child(status_panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 6)
	status_panel.add_child(hbox)

	var thumb: TextureRect = TextureRect.new()
	thumb.texture = PORTRAIT_KAELEN
	thumb.custom_minimum_size = Vector2(32.0, 32.0)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(thumb)

	var bars_v: VBoxContainer = VBoxContainer.new()
	bars_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_v.add_theme_constant_override(&"separation", 2)
	hbox.add_child(bars_v)

	var top_row: HBoxContainer = HBoxContainer.new()
	bars_v.add_child(top_row)

	_hp_label = Label.new()
	_hp_label.text = "HP 100/100"
	UiStyleHelper.style_label(_hp_label, 7, UiStyleHelper.COL_TEXT)
	top_row.add_child(_hp_label)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(spacer)

	_score_label = Label.new()
	_score_label.text = "Nucleos: 0"
	UiStyleHelper.style_label(_score_label, 7, Color(0.45, 0.92, 1.0, 1.0))
	top_row.add_child(_score_label)

	_hp_bar = _make_bar(Color(0.84, 0.22, 0.30, 1.0), 100.0)
	bars_v.add_child(_hp_bar)

	_energy_bar = _make_bar(Color(0.24, 0.80, 0.96, 1.0), 100.0)
	_energy_bar.value = 40.0
	bars_v.add_child(_energy_bar)

	_bm3_label = Label.new()
	_bm3_label.text = "Forca: 40%"
	UiStyleHelper.style_label(_bm3_label, 7, UiStyleHelper.COL_MUTED)
	bars_v.add_child(_bm3_label)

	# Combo Hit Counter under status card
	_combo_label = Label.new()
	_combo_label.position = Vector2(10.0, 56.0)
	_combo_label.visible = false
	UiStyleHelper.style_label(_combo_label, 11, UiStyleHelper.COL_GOLD)
	_combo_label.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.14, 1.0))
	_combo_label.add_theme_constant_override(&"outline_size", 3)
	add_child(_combo_label)

	# Top-right objective card + compass
	var obj_panel: PanelContainer = PanelContainer.new()
	obj_panel.position = Vector2(310.0, 6.0)
	obj_panel.custom_minimum_size = Vector2(164.0, 38.0)
	obj_panel.focus_mode = Control.FOCUS_NONE
	obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_panel.add_theme_stylebox_override(&"panel", UiStyleHelper.make_panel_style())
	add_child(obj_panel)

	var obj_v: VBoxContainer = VBoxContainer.new()
	obj_v.add_theme_constant_override(&"separation", 1)
	obj_panel.add_child(obj_v)

	var obj_hdr_row: HBoxContainer = HBoxContainer.new()
	obj_v.add_child(obj_hdr_row)

	var obj_hdr: Label = Label.new()
	obj_hdr.text = "ATO I — GEADA RUBRA"
	UiStyleHelper.style_label(obj_hdr, 7, UiStyleHelper.COL_GOLD)
	obj_hdr_row.add_child(obj_hdr)

	var sp2: Control = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_hdr_row.add_child(sp2)

	_compass_label = Label.new()
	_compass_label.text = ""
	UiStyleHelper.style_label(_compass_label, 7, Color(0.48, 0.94, 1.0, 1.0))
	obj_hdr_row.add_child(_compass_label)

	_objective_label = Label.new()
	_objective_label.text = "Fale com o Sabio Aldric."
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyleHelper.style_label(_objective_label, 7, UiStyleHelper.COL_TEXT)
	obj_v.add_child(_objective_label)

	# Boss HP Bar (bottom-center, classic Souls/SNES style so arena & dragon stay clear)
	_boss_box = PanelContainer.new()
	_boss_box.position = Vector2(110.0, 224.0)
	_boss_box.custom_minimum_size = Vector2(260.0, 26.0)
	_boss_box.focus_mode = Control.FOCUS_NONE
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	_boss_box.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(Color(0.35, 0.85, 1.0, 1.0))
	)
	add_child(_boss_box)

	var boss_v: VBoxContainer = VBoxContainer.new()
	boss_v.add_theme_constant_override(&"separation", 2)
	_boss_box.add_child(boss_v)

	_boss_name_label = Label.new()
	_boss_name_label.text = "KRAVOK-VEYR"
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_boss_name_label, 8, Color(0.65, 0.94, 1.0, 1.0))
	boss_v.add_child(_boss_name_label)

	_boss_bar = _make_bar(Color(0.28, 0.72, 0.96, 1.0), 220.0)
	boss_v.add_child(_boss_bar)

	# Center notification banner
	_banner_panel = PanelContainer.new()
	_banner_panel.position = Vector2(95.0, 90.0)
	_banner_panel.custom_minimum_size = Vector2(290.0, 38.0)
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
	UiStyleHelper.style_label(_banner_title, 10, UiStyleHelper.COL_GOLD)
	ban_v.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_banner_sub, 8, UiStyleHelper.COL_TEXT)
	ban_v.add_child(_banner_sub)

	# Compact bottom key hint (centered inside 480px viewport with safe margins)
	var hint: Label = Label.new()
	hint.text = "WASD Mover | J/Espaco Combo | K Dash | L/Q BM3 | E Interagir | Esc Pausa"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -13.0
	hint.offset_bottom = -1.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(hint, 7, Color(0.80, 0.88, 0.96, 0.86))
	hint.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	hint.add_theme_constant_override(&"outline_size", 2)
	add_child(hint)

	# Dialogue Box (bottom overlay)
	_dlg_panel = PanelContainer.new()
	_dlg_panel.position = Vector2(24.0, 180.0)
	_dlg_panel.custom_minimum_size = Vector2(432.0, 74.0)
	_dlg_panel.focus_mode = Control.FOCUS_NONE
	_dlg_panel.visible = false
	_dlg_panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(_dlg_panel)

	var dlg_h: HBoxContainer = HBoxContainer.new()
	dlg_h.add_theme_constant_override(&"separation", 8)
	_dlg_panel.add_child(dlg_h)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.custom_minimum_size = Vector2(60.0, 60.0)
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dlg_h.add_child(_dlg_portrait)

	var dlg_v: VBoxContainer = VBoxContainer.new()
	dlg_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_v.add_theme_constant_override(&"separation", 3)
	dlg_h.add_child(dlg_v)

	_dlg_speaker = Label.new()
	UiStyleHelper.style_label(_dlg_speaker, 9, UiStyleHelper.COL_GOLD)
	dlg_v.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiStyleHelper.style_label(_dlg_text, 8, UiStyleHelper.COL_TEXT)
	dlg_v.add_child(_dlg_text)

	var dlg_prompt: Label = Label.new()
	dlg_prompt.text = "[E / Espaco] Continuar >>"
	dlg_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyleHelper.style_label(dlg_prompt, 7, Color(0.45, 0.90, 0.98, 1.0))
	dlg_v.add_child(dlg_prompt)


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


func _make_bar(fill_col: Color, max_val: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = max_val
	bar.value = max_val
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, 6.0)
	bar.focus_mode = Control.FOCUS_NONE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.05, 0.07, 0.12, 1.0)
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
	_hp_bar.value = float(current)
	_hp_label.text = "HP %d/%d" % [current, max_hp]
	_low_hp_active = current > 0 and float(current) / float(maxi(1, max_hp)) <= 0.32
	if not _low_hp_active and _low_hp_overlay != null:
		_low_hp_overlay.color.a = 0.0


func _on_player_energy_changed(current: float, max_energy: float) -> void:
	_energy_bar.max_value = max_energy
	_energy_bar.value = current
	if current >= max_energy:
		_bm3_label.text = "[L / Q] 3o DESPERTAR PRONTO!"
		_bm3_label.add_theme_color_override(&"font_color", UiStyleHelper.COL_GOLD)
	else:
		_bm3_label.text = "Forca: %d%%" % int(roundf((current / maxf(1.0, max_energy)) * 100.0))
		_bm3_label.add_theme_color_override(&"font_color", UiStyleHelper.COL_MUTED)


func _on_bm3_state_changed(active: bool, time_left: float, _duration: float) -> void:
	if active:
		_bm3_label.text = "3o DESPERTAR ATIVO (%.1fs)" % time_left
		_bm3_label.add_theme_color_override(&"font_color", UiStyleHelper.COL_GOLD)


func _on_combo_updated(hits: int, _timer_ratio: float) -> void:
	if hits >= 2:
		_combo_label.text = "%d HIT COMBO!" % hits
		_combo_label.visible = true
	else:
		_combo_label.visible = false


func _on_score_changed(new_score: int) -> void:
	_score_label.text = "Nucleos: %d" % new_score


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
	_boss_bar.value = float(max_hp)
	_boss_box.visible = true


func _on_boss_health_changed(current: int, max_hp: int) -> void:
	_boss_bar.max_value = float(max_hp)
	_boss_bar.value = float(current)


func _on_boss_phase_changed(_phase: int, subtitle: String) -> void:
	_boss_name_label.text = subtitle
	_boss_box.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(Color(0.95, 0.34, 0.45, 1.0))
	)
	_show_banner("FASE 2 — FURIA GLACIAL!", "Desvie dos circulos glaciais no chao!", 2.8)


func _on_boss_defeated(boss_name: String) -> void:
	_boss_box.visible = false
	_show_banner(
		"%s REPELIDO!" % boss_name.to_upper(),
		"Ato I concluido! Fale com o Sabio Aldric ou salve no Cristal Core.",
		4.2
	)


func _on_dialogue_requested(entries: Array[Dictionary]) -> void:
	if entries.is_empty():
		return
	_dlg_queue = entries
	_dlg_index = 0
	_dlg_active = true
	_dlg_panel.visible = true
	GameManager.set_state(GameManager.GameState.DIALOGUE)
	_render_dialogue_entry()


func _render_dialogue_entry() -> void:
	var item: Dictionary = _dlg_queue[_dlg_index]
	_dlg_speaker.text = str(item.get("speaker", "???"))
	_dlg_full_text = str(item.get("text", ""))
	_dlg_text.text = _dlg_full_text
	_dlg_chars_shown = 0.0
	_dlg_text.visible_characters = 0
	var p_key: String = str(item.get("portrait", "kaelen"))
	if p_key == "aldric":
		_dlg_portrait.texture = PORTRAIT_ALDRIC
	elif p_key == "kravok":
		_dlg_portrait.texture = PORTRAIT_KRAVOK
	elif p_key == "caldris":
		_dlg_portrait.texture = PORTRAIT_CALDRIS
	else:
		_dlg_portrait.texture = PORTRAIT_KAELEN


func _advance_dialogue() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_dlg_index += 1
	if _dlg_index >= _dlg_queue.size():
		_dlg_active = false
		_dlg_panel.visible = false
		GameManager.set_state(GameManager.GameState.PLAYING)
		EventBus.dialogue_finished.emit()
	else:
		_render_dialogue_entry()
