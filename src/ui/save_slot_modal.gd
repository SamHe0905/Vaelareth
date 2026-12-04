class_name SaveSlotModal
extends PanelContainer

signal slot_chosen(slot_idx: int)
signal dismissed

const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_CANCEL: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")

var is_save_mode: bool = false

var _focus_guard: UiFocusGuard
var _title_lbl: Label
var _slot_btns: Array[Button] = []
var _back_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override(&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD))
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_build_ui()
	visible = false
	_focus_guard.set_active(false)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close_modal()
		get_viewport().set_input_as_handled()


func open_modal(save_mode: bool) -> void:
	is_save_mode = save_mode
	_title_lbl.text = "SALVAR PROGRESSO (3 SLOTS)" if save_mode else "CARREGAR JORNADA (3 SLOTS)"
	_refresh_slots()
	visible = true
	_focus_guard.set_active(true)
	_focus_guard.focus_first_deferred()


func close_modal() -> void:
	if not visible:
		return
	EventBus.ui_sfx_requested.emit(SFX_CANCEL)
	visible = false
	_focus_guard.set_active(false)
	dismissed.emit()


func _build_ui() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 5)
	add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_title_lbl, 9, UiStyleHelper.COL_GOLD, true)
	vbox.add_child(_title_lbl)

	for i: int in range(3):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(280.0, 26.0)
		UiStyleHelper.style_button(btn, 7)
		btn.pressed.connect(_on_slot_pressed.bind(i))
		btn.focus_entered.connect(_play_move)
		vbox.add_child(btn)
		_slot_btns.append(btn)

	_back_btn = Button.new()
	_back_btn.text = "VOLTAR [ESC]"
	UiStyleHelper.style_button(_back_btn, 7)
	_back_btn.pressed.connect(close_modal)
	_back_btn.focus_entered.connect(_play_move)
	vbox.add_child(_back_btn)


func _refresh_slots() -> void:
	var focusables: Array[Control] = []
	for i: int in range(3):
		var btn: Button = _slot_btns[i]
		var has_s: bool = SaveManager.has_slot(i)
		if has_s:
			var loaded: Dictionary = SaveManager.load_slot(i)
			var data: Dictionary = loaded.get("data", {}) as Dictionary
			var rid: String = str(data.get("current_region_id", "geada_rubra"))
			var reg_name: String = str(CampaignRegistry.get_region(rid).get("name", rid))
			var tier_idx: int = int(data.get("weapon_tier", 0))
			var tier_name: String = str(CampaignRegistry.get_weapon_tier(tier_idx).get("name", ""))
			var prog: Dictionary = data.get("progression", {}) as Dictionary
			var lv: int = int(prog.get("level", 1))
			var secs: int = int(float(prog.get("playtime_sec", 0.0)))
			var ng: int = int(data.get("ng_plus_cycle", 0))
			var ng_tag: String = " [NG+%d]" % ng if ng > 0 else ""
			@warning_ignore("integer_division")
			var mins: int = secs / 60
			@warning_ignore("integer_division")
			var hrs: int = mins / 60
			btn.text = "SLOT %d: %s | NV %d | %s | %02d:%02d%s" % [
				i + 1, reg_name, lv, tier_name, hrs, mins % 60, ng_tag
			]
			btn.disabled = false
		else:
			btn.text = "SLOT %d: --- VAZIO ---" % (i + 1)
			btn.disabled = not is_save_mode
		if not btn.disabled:
			focusables.append(btn)
	focusables.append(_back_btn)
	_focus_guard.bind_vertical_cycle(focusables)


func _on_slot_pressed(idx: int) -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	visible = false
	_focus_guard.set_active(false)
	slot_chosen.emit(idx)


func _play_move() -> void:
	if visible:
		EventBus.ui_sfx_requested.emit(SFX_MOVE)
