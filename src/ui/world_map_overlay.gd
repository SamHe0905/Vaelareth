class_name WorldMapOverlay
extends CanvasLayer

const MAP_BG: Texture2D = preload("res://src/assets/sprites/world_map_bg.png")
const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_CANCEL: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")
const SFX_WARP: AudioStream = preload("res://src/assets/sfx/sfx_warp.wav")

var _focus_guard: UiFocusGuard
var _pin_buttons: Array[Button] = []
var _region_ids: Array[String] = []
var _selected_region_id: String = "geada_rubra"
var _title_lbl: Label
var _sub_lbl: Label
var _status_lbl: Label
var _travel_btn: Button
var _close_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_build_ui()
	visible = false
	_focus_guard.set_active(false)
	EventBus.world_map_requested.connect(open_map)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		close_map()
		get_viewport().set_input_as_handled()


func open_map() -> void:
	if visible:
		return
	visible = true
	GameManager.set_state(GameManager.GameState.WORLD_MAP)
	_refresh_pins()
	_focus_guard.set_active(true)
	_focus_guard.focus_first_deferred()


func close_map() -> void:
	if not visible:
		return
	EventBus.ui_sfx_requested.emit(SFX_CANCEL)
	visible = false
	_focus_guard.set_active(false)
	GameManager.set_state(GameManager.GameState.PLAYING)


func _build_ui() -> void:
	var bg: TextureRect = TextureRect.new()
	bg.texture = MAP_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.position = Vector2(8.0, 6.0)
	top_bar.custom_minimum_size = Vector2(464.0, 22.0)
	top_bar.focus_mode = Control.FOCUS_NONE
	top_bar.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(top_bar)

	var hdr: Label = Label.new()
	hdr.text = (
		"ATLAS DE VAELARETH — DEMO (PROLOGO & ATO I)"
		if GameManager.VERTICAL_SLICE_MODE
		else "ATLAS CONTINENTAL DE VAELARETH — REDE DE PORTAIS WARP"
	)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(hdr, 7, UiStyleHelper.COL_GOLD, true)
	top_bar.add_child(hdr)

	var pin_layer: Control = Control.new()
	pin_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pin_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pin_layer)

	for reg: Dictionary in CampaignRegistry.REGIONS:
		var r_id: String = str(reg.get("id", ""))
		var pos: Vector2 = reg.get("map_pos", Vector2(240.0, 135.0)) as Vector2
		var btn: Button = Button.new()
		btn.text = str(reg.get("act", 1))
		btn.position = pos - Vector2(10.0, 10.0)
		btn.custom_minimum_size = Vector2(20.0, 18.0)
		UiStyleHelper.style_button(btn, 7)
		btn.focus_entered.connect(_on_pin_focused.bind(r_id))
		btn.pressed.connect(_on_pin_pressed.bind(r_id))
		pin_layer.add_child(btn)
		_pin_buttons.append(btn)
		_region_ids.append(r_id)

	var info_panel: PanelContainer = PanelContainer.new()
	info_panel.position = Vector2(8.0, 212.0)
	info_panel.custom_minimum_size = Vector2(464.0, 52.0)
	info_panel.focus_mode = Control.FOCUS_NONE
	info_panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(info_panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 8)
	info_panel.add_child(hbox)

	var text_v: VBoxContainer = VBoxContainer.new()
	text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_v.add_theme_constant_override(&"separation", 1)
	hbox.add_child(text_v)

	_title_lbl = Label.new()
	UiStyleHelper.style_label(_title_lbl, 8, UiStyleHelper.COL_GOLD, true)
	text_v.add_child(_title_lbl)

	_sub_lbl = Label.new()
	UiStyleHelper.style_label(_sub_lbl, 6, UiStyleHelper.COL_TEXT)
	text_v.add_child(_sub_lbl)

	_status_lbl = Label.new()
	UiStyleHelper.style_label(_status_lbl, 6, Color(0.55, 0.94, 1.0, 1.0))
	text_v.add_child(_status_lbl)

	var btn_v: VBoxContainer = VBoxContainer.new()
	btn_v.add_theme_constant_override(&"separation", 3)
	hbox.add_child(btn_v)

	_travel_btn = Button.new()
	_travel_btn.text = "VIAJAR [ENTER]"
	UiStyleHelper.style_button(_travel_btn, 7)
	_travel_btn.pressed.connect(_on_travel_pressed)
	btn_v.add_child(_travel_btn)

	_close_btn = Button.new()
	_close_btn.text = "FECHAR [ESC]"
	UiStyleHelper.style_button(_close_btn, 7)
	_close_btn.pressed.connect(close_map)
	btn_v.add_child(_close_btn)


func get_visible_region_ids() -> Array[String]:
	var out: Array[String] = []
	for i: int in range(_pin_buttons.size()):
		if _pin_buttons[i].visible:
			out.append(_region_ids[i])
	return out


func _refresh_pins() -> void:
	var focusables: Array[Control] = []
	for i: int in range(_pin_buttons.size()):
		var btn: Button = _pin_buttons[i]
		var r_id: String = _region_ids[i]
		if not GameManager.is_region_visible_in_slice(r_id):
			btn.visible = false
			btn.disabled = true
			continue
		btn.visible = true
		var reg: Dictionary = CampaignRegistry.get_region(r_id)
		var unlocked: bool = GameManager.is_region_unlocked(r_id)
		var done_flag: String = str(reg.get("done_flag", ""))
		var completed: bool = not done_flag.is_empty() and GameManager.get_flag(done_flag)
		var is_here: bool = (r_id == GameManager.current_region_id)
		btn.disabled = not unlocked
		if is_here:
			btn.text = "*"
			btn.modulate = Color(1.0, 0.88, 0.34, 1.0)
		elif completed:
			btn.text = "V"
			btn.modulate = Color(0.42, 0.96, 0.65, 1.0)
		elif unlocked:
			var is_side: bool = bool(reg.get("is_side", false))
			btn.text = ("+%d" if is_side else "%d") % int(reg.get("act", 1))
			btn.modulate = reg.get("color", Color(0.45, 0.92, 1.0, 1.0)) as Color
		else:
			btn.text = "?"
			btn.modulate = Color(0.42, 0.46, 0.56, 0.65)
		if unlocked:
			focusables.append(btn)
	focusables.append(_close_btn)
	_focus_guard.bind_vertical_cycle(focusables)
	_update_selected_info(GameManager.current_region_id)


func _update_selected_info(region_id: String) -> void:
	_selected_region_id = region_id
	var reg: Dictionary = CampaignRegistry.get_region(region_id)
	_title_lbl.text = str(reg.get("name", "")).to_upper()
	_sub_lbl.text = str(reg.get("subtitle", ""))
	var is_here: bool = (region_id == GameManager.current_region_id)
	var unlocked: bool = GameManager.is_region_unlocked(region_id)
	var done_flag: String = str(reg.get("done_flag", ""))
	var done: bool = not done_flag.is_empty() and GameManager.get_flag(done_flag)
	var pending: Array[Dictionary] = QuestRegistry.get_region_pending_quests(
		region_id, GameManager.progression.quest_states, GameManager.story_flags
	)
	var q_note: String = (
		" | %d MISSAO SECUNDARIA" % pending.size() if not pending.is_empty() else ""
	)
	if is_here:
		_status_lbl.text = "LOCALIZACAO ATUAL" + q_note
	elif done:
		_status_lbl.text = "CONCLUIDA — PORTAL ATIVO" + q_note
	elif unlocked:
		_status_lbl.text = "DESBLOQUEADA — PRONTA PARA WARP" + q_note
	else:
		_status_lbl.text = "SELADA — AVANCE NA CAMPANHA"
	_travel_btn.disabled = (not unlocked) or is_here


func _on_pin_focused(region_id: String) -> void:
	if visible:
		EventBus.ui_sfx_requested.emit(SFX_MOVE)
		_update_selected_info(region_id)


func _on_pin_pressed(region_id: String) -> void:
	_update_selected_info(region_id)
	if region_id != GameManager.current_region_id and GameManager.is_region_unlocked(region_id):
		_perform_warp(region_id)
	else:
		EventBus.ui_sfx_requested.emit(SFX_CONFIRM)


func _on_travel_pressed() -> void:
	if (
		_selected_region_id != GameManager.current_region_id
		and GameManager.is_region_unlocked(_selected_region_id)
	):
		_perform_warp(_selected_region_id)


func _perform_warp(region_id: String) -> void:
	EventBus.sfx_requested.emit(SFX_WARP, 0.0)
	visible = false
	_focus_guard.set_active(false)
	GameManager.travel_to_region(region_id)
