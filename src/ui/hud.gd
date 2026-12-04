extends CanvasLayer

const PORTRAIT_KAELEN: Texture2D = preload("res://src/assets/portraits/portrait_kaelen.png")
const PORTRAIT_ALDRIC: Texture2D = preload("res://src/assets/portraits/portrait_aldric.png")
const PORTRAIT_KRAVOK: Texture2D = preload("res://src/assets/portraits/portrait_kravok.png")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")

var _hp_bar: ProgressBar
var _hp_label: Label
var _energy_bar: ProgressBar
var _bm3_label: Label
var _score_label: Label
var _objective_label: Label
var _boss_box: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween

# Dialogue box controls
var _dlg_panel: PanelContainer
var _dlg_portrait: TextureRect
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_queue: Array[Dictionary] = []
var _dlg_index: int = 0
var _dlg_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_ui()
	EventBus.player_health_changed.connect(_on_player_health_changed)
	EventBus.player_energy_changed.connect(_on_player_energy_changed)
	EventBus.bm3_state_changed.connect(_on_bm3_state_changed)
	EventBus.score_changed.connect(_on_score_changed)
	EventBus.objective_updated.connect(_on_objective_updated)
	EventBus.rune_word_learned.connect(_on_rune_word_learned)
	EventBus.save_notification_requested.connect(_on_save_notification)
	EventBus.boss_encounter_started.connect(_on_boss_started)
	EventBus.boss_health_changed.connect(_on_boss_health_changed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.dialogue_requested.connect(_on_dialogue_requested)


func _unhandled_input(event: InputEvent) -> void:
	if not _dlg_active:
		return
	var advance: bool = (
		event.is_action_pressed(&"interact")
		or event.is_action_pressed(&"ui_accept")
		or event.is_action_pressed(&"attack")
	)
	if advance:
		_advance_dialogue()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	# Top-left status card
	var status_panel: PanelContainer = PanelContainer.new()
	status_panel.position = Vector2(6.0, 6.0)
	status_panel.custom_minimum_size = Vector2(158.0, 44.0)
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
	_energy_bar.value = 35.0
	bars_v.add_child(_energy_bar)

	_bm3_label = Label.new()
	_bm3_label.text = "Forca: carregando..."
	UiStyleHelper.style_label(_bm3_label, 7, UiStyleHelper.COL_MUTED)
	bars_v.add_child(_bm3_label)

	# Top-right objective card
	var obj_panel: PanelContainer = PanelContainer.new()
	obj_panel.position = Vector2(316.0, 6.0)
	obj_panel.custom_minimum_size = Vector2(158.0, 32.0)
	obj_panel.focus_mode = Control.FOCUS_NONE
	obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_panel.add_theme_stylebox_override(&"panel", UiStyleHelper.make_panel_style())
	add_child(obj_panel)

	var obj_v: VBoxContainer = VBoxContainer.new()
	obj_v.add_theme_constant_override(&"separation", 1)
	obj_panel.add_child(obj_v)

	var obj_hdr: Label = Label.new()
	obj_hdr.text = "ATO I — GEADA RUBRA"
	UiStyleHelper.style_label(obj_hdr, 7, UiStyleHelper.COL_GOLD)
	obj_v.add_child(obj_hdr)

	_objective_label = Label.new()
	_objective_label.text = "Fale com o Sabio Aldric."
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyleHelper.style_label(_objective_label, 7, UiStyleHelper.COL_TEXT)
	obj_v.add_child(_objective_label)

	# Boss HP Bar (top-center, hidden initially)
	_boss_box = PanelContainer.new()
	_boss_box.position = Vector2(120.0, 54.0)
	_boss_box.custom_minimum_size = Vector2(240.0, 26.0)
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

	# Center notification banner (Word Wall / Save / Victory)
	_banner_panel = PanelContainer.new()
	_banner_panel.position = Vector2(95.0, 88.0)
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

	# Bottom compact key hint
	var hint: Label = Label.new()
	hint.text = (
		"WASD Mover | J/Espaco Combo | K/Shift Dash | "
		+ "L/Q 3o Despertar | E Interagir | Esc Pausa"
	)
	hint.position = Vector2(0.0, 257.0)
	hint.size = Vector2(480.0, 12.0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(hint, 7, Color(0.75, 0.84, 0.94, 0.82))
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


func _on_score_changed(new_score: int) -> void:
	_score_label.text = "Nucleos: %d" % new_score


func _on_objective_updated(text: String) -> void:
	_objective_label.text = text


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
	_dlg_text.text = str(item.get("text", ""))
	var p_key: String = str(item.get("portrait", "kaelen"))
	if p_key == "aldric":
		_dlg_portrait.texture = PORTRAIT_ALDRIC
	elif p_key == "kravok":
		_dlg_portrait.texture = PORTRAIT_KRAVOK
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
