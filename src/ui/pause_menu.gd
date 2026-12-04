extends CanvasLayer

signal manual_save_requested

const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_CANCEL: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")

var _focus_guard: UiFocusGuard
var _backdrop: ColorRect
var _panel: PanelContainer
var _options_panel: OptionsPanel
var _save_slot_modal: SaveSlotModal
var _resume_btn: Button
var _journal_btn: Button
var _map_btn: Button
var _save_btn: Button
var _options_btn: Button
var _menu_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_build_ui()
	visible = false
	_focus_guard.set_active(false)
	EventBus.game_state_changed.connect(_on_game_state_changed)


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.02, 0.03, 0.06, 0.65)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.focus_mode = Control.FOCUS_NONE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	_panel = PanelContainer.new()
	_panel.focus_mode = Control.FOCUS_NONE
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -116.0
	_panel.offset_right = 116.0
	_panel.offset_top = -98.0
	_panel.offset_bottom = 98.0
	_panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(UiStyleHelper.COL_GOLD)
	)
	add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 5)
	_panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PAUSA — VAELARETH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(title, 10, UiStyleHelper.COL_GOLD)
	vbox.add_child(title)

	_resume_btn = _make_btn("Retomar", _on_resume)
	_journal_btn = _make_btn("Grimorio & Diario [TAB]", _on_journal)
	_map_btn = _make_btn("Mapa Continental", _on_world_map)
	_save_btn = _make_btn("Salvar (3 Slots)", _on_save)
	_options_btn = _make_btn("Opcoes", _on_options)
	_menu_btn = _make_btn("Menu Principal", _on_main_menu)
	vbox.add_child(_resume_btn)
	vbox.add_child(_journal_btn)
	vbox.add_child(_map_btn)
	vbox.add_child(_save_btn)
	vbox.add_child(_options_btn)
	vbox.add_child(_menu_btn)

	_options_panel = OptionsPanel.new()
	_options_panel.set_anchors_preset(Control.PRESET_CENTER)
	_options_panel.offset_left = -165.0
	_options_panel.offset_right = 165.0
	_options_panel.offset_top = -114.0
	_options_panel.offset_bottom = 114.0
	_options_panel.dismissed.connect(_on_options_dismissed)
	add_child(_options_panel)

	_save_slot_modal = SaveSlotModal.new()
	_save_slot_modal.set_anchors_preset(Control.PRESET_CENTER)
	_save_slot_modal.offset_left = -156.0
	_save_slot_modal.offset_right = 156.0
	_save_slot_modal.offset_top = -78.0
	_save_slot_modal.offset_bottom = 78.0
	_save_slot_modal.slot_chosen.connect(_on_save_slot_picked)
	_save_slot_modal.dismissed.connect(_on_save_modal_dismissed)
	add_child(_save_slot_modal)

	var controls: Array[Control] = [
		_resume_btn, _journal_btn, _map_btn, _save_btn, _options_btn, _menu_btn
	]
	_focus_guard.bind_vertical_cycle(controls)


func _make_btn(label: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = label
	UiStyleHelper.style_button(b, 8)
	b.pressed.connect(cb)
	b.focus_entered.connect(_play_move)
	return b


func _on_game_state_changed(new_state: int) -> void:
	var is_paused: bool = (new_state == GameManager.GameState.PAUSED)
	visible = is_paused
	_options_panel.visible = false
	_save_slot_modal.visible = false
	_focus_guard.set_active(is_paused)
	if is_paused:
		_map_btn.disabled = (
			not GameManager.get_flag("act1_done") and GameManager.unlocked_regions.size() <= 1
		)
		_focus_guard.focus_first_deferred()


func _on_journal() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.set_state(GameManager.GameState.PLAYING)
	EventBus.journal_requested.emit(0)


func _on_world_map() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.set_state(GameManager.GameState.PLAYING)
	EventBus.world_map_requested.emit()


func _on_resume() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CANCEL)
	GameManager.set_state(GameManager.GameState.PLAYING)


func _on_save() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_focus_guard.set_active(false)
	_save_slot_modal.open_modal(true)


func _on_save_slot_picked(slot_idx: int) -> void:
	GameManager.active_save_slot = slot_idx
	manual_save_requested.emit()
	_focus_guard.set_active(true)
	_resume_btn.grab_focus.call_deferred()


func _on_save_modal_dismissed() -> void:
	_focus_guard.set_active(true)
	_save_btn.grab_focus.call_deferred()


func _on_options() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	_focus_guard.set_active(false)
	_options_panel.open_panel()


func _on_options_dismissed() -> void:
	_focus_guard.set_active(true)
	_options_btn.grab_focus.call_deferred()


func _on_main_menu() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.change_scene(GameManager.MAIN_MENU_SCENE, GameManager.GameState.MAIN_MENU)


func _play_move() -> void:
	if visible:
		EventBus.ui_sfx_requested.emit(SFX_MOVE)
