extends CanvasLayer

const SFX_GAMEOVER: AudioStream = preload("res://src/assets/sfx/sfx_gameover.wav")
const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")

var _focus_guard: UiFocusGuard
var _retry_btn: Button
var _load_btn: Button
var _menu_btn: Button


func _ready() -> void:
	_focus_guard = UiFocusGuard.new()
	add_child(_focus_guard)
	_build_ui()
	EventBus.sfx_requested.emit(SFX_GAMEOVER, 0.0)
	_focus_guard.focus_first_deferred()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.08, 0.03, 0.05, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.focus_mode = Control.FOCUS_NONE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var panel: PanelContainer = PanelContainer.new()
	panel.focus_mode = Control.FOCUS_NONE
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -135.0
	panel.offset_right = 135.0
	panel.offset_top = -76.0
	panel.offset_bottom = 76.0
	panel.add_theme_stylebox_override(
		&"panel", UiStyleHelper.make_panel_style(Color(0.86, 0.24, 0.30, 1.0))
	)
	add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 7)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "KAELEN TOMBOU EM GEADA RUBRA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(title, 11, Color(0.95, 0.34, 0.38, 1.0))
	vbox.add_child(title)

	var info: Label = Label.new()
	info.text = "Nucleos Coletados: %d" % GameManager.score
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(info, 9, UiStyleHelper.COL_MUTED)
	vbox.add_child(info)

	_retry_btn = _make_btn("Reiniciar Ato I", _on_retry)
	_load_btn = _make_btn("Carregar Ultimo Save (Slot 0)", _on_load_save)
	_load_btn.disabled = not SaveManager.has_slot(0)
	_menu_btn = _make_btn("Menu Principal", _on_menu)
	vbox.add_child(_retry_btn)
	vbox.add_child(_load_btn)
	vbox.add_child(_menu_btn)

	var controls: Array[Control] = [_retry_btn, _load_btn, _menu_btn]
	_focus_guard.bind_vertical_cycle(controls)


func _make_btn(label: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = label
	UiStyleHelper.style_button(b, 9)
	b.pressed.connect(cb)
	b.focus_entered.connect(_play_move)
	return b


func _on_retry() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.start_new_game(GameManager.selected_style_id)


func _on_load_save() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.continue_saved_game()


func _on_menu() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.change_scene(GameManager.MAIN_MENU_SCENE, GameManager.GameState.MAIN_MENU)


func _play_move() -> void:
	EventBus.ui_sfx_requested.emit(SFX_MOVE)
