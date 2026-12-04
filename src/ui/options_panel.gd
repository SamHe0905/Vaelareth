class_name OptionsPanel
extends PanelContainer

signal dismissed

const SFX_MOVE: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_CONFIRM: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_CANCEL: AudioStream = preload("res://src/assets/sfx/sfx_ui_cancel.wav")

var _focus_guard: UiFocusGuard
var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _amb_slider: HSlider
var _ui_slider: HSlider
var _fs_check: CheckBox
var _crt_check: CheckBox
var _crt_slider: HSlider
var _close_btn: Button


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
		_close()
		get_viewport().set_input_as_handled()


func open_panel() -> void:
	_load_values()
	visible = true
	_focus_guard.set_active(true)
	_focus_guard.focus_first_deferred()


func _close() -> void:
	EventBus.ui_sfx_requested.emit(SFX_CANCEL)
	SaveManager.save_settings()
	visible = false
	_focus_guard.set_active(false)
	dismissed.emit()


func _build_ui() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 4)
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "OPCOES — AUDIO & VIDEO 16-BIT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(title, 10, UiStyleHelper.COL_GOLD)
	vbox.add_child(title)

	_master_slider = _add_volume_row(vbox, "Master", "master", &"Master")
	_music_slider = _add_volume_row(vbox, "Musica", "music", &"Music")
	_sfx_slider = _add_volume_row(vbox, "Efeitos (SFX)", "sfx", &"SFX")
	_amb_slider = _add_volume_row(vbox, "Ambiencia", "ambience", &"Ambience")
	_ui_slider = _add_volume_row(vbox, "Interface (UI)", "ui", &"UI")

	_fs_check = CheckBox.new()
	_fs_check.text = "Tela Cheia Exclusiva (F11 / Alt+Enter)"
	_fs_check.add_theme_font_size_override(&"font_size", 9)
	_fs_check.toggled.connect(_on_fullscreen_toggled)
	_fs_check.focus_entered.connect(_play_move)
	vbox.add_child(_fs_check)

	_crt_check = CheckBox.new()
	_crt_check.text = "Filtro CRT Sony PVM (F10)"
	_crt_check.add_theme_font_size_override(&"font_size", 9)
	_crt_check.toggled.connect(_on_crt_toggled)
	_crt_check.focus_entered.connect(_play_move)
	vbox.add_child(_crt_check)

	var crt_row: HBoxContainer = HBoxContainer.new()
	crt_row.add_theme_constant_override(&"separation", 6)
	vbox.add_child(crt_row)

	var crt_lbl: Label = Label.new()
	crt_lbl.text = "Intensidade CRT"
	crt_lbl.custom_minimum_size = Vector2(92.0, 0.0)
	UiStyleHelper.style_label(crt_lbl, 8, UiStyleHelper.COL_TEXT)
	crt_row.add_child(crt_lbl)

	_crt_slider = HSlider.new()
	_crt_slider.min_value = 0.4
	_crt_slider.max_value = 1.4
	_crt_slider.step = 0.1
	_crt_slider.custom_minimum_size = Vector2(120.0, 12.0)
	_crt_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crt_slider.value_changed.connect(_on_crt_intensity_changed)
	_crt_slider.focus_entered.connect(_play_move)
	crt_row.add_child(_crt_slider)

	_close_btn = Button.new()
	_close_btn.text = "Voltar"
	UiStyleHelper.style_button(_close_btn, 9)
	_close_btn.pressed.connect(_close)
	_close_btn.focus_entered.connect(_play_move)
	vbox.add_child(_close_btn)

	var cycle: Array[Control] = [
		_master_slider,
		_music_slider,
		_sfx_slider,
		_amb_slider,
		_ui_slider,
		_fs_check,
		_crt_check,
		_crt_slider,
		_close_btn,
	]
	_focus_guard.bind_vertical_cycle(cycle)


func _add_volume_row(
	parent: VBoxContainer, label_text: String, key: String, bus_name: StringName
) -> HSlider:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	parent.add_child(row)

	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(92.0, 0.0)
	UiStyleHelper.style_label(lbl, 9, UiStyleHelper.COL_TEXT)
	row.add_child(lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(120.0, 12.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(_on_bus_slider_changed.bind(key, bus_name))
	slider.focus_entered.connect(_play_move)
	row.add_child(slider)
	return slider


func _load_values() -> void:
	_master_slider.set_value_no_signal(float(SaveManager.get_setting("audio", "master", 0.85)))
	_music_slider.set_value_no_signal(float(SaveManager.get_setting("audio", "music", 0.70)))
	_sfx_slider.set_value_no_signal(float(SaveManager.get_setting("audio", "sfx", 0.85)))
	_amb_slider.set_value_no_signal(float(SaveManager.get_setting("audio", "ambience", 0.65)))
	_ui_slider.set_value_no_signal(float(SaveManager.get_setting("audio", "ui", 0.80)))
	_fs_check.set_pressed_no_signal(bool(SaveManager.get_setting("video", "fullscreen", false)))
	_crt_check.set_pressed_no_signal(bool(SaveManager.get_setting("video", "crt_pvm", true)))
	_crt_slider.set_value_no_signal(float(SaveManager.get_setting("video", "crt_intensity", 1.0)))


func _on_bus_slider_changed(val: float, key: String, bus_name: StringName) -> void:
	AudioManager.set_bus_volume(bus_name, val)
	SaveManager.set_setting("audio", key, val)
	SaveManager.save_settings()


func _on_fullscreen_toggled(enabled: bool) -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	GameManager.apply_fullscreen(enabled)
	SaveManager.set_setting("video", "fullscreen", enabled)
	SaveManager.save_settings()


func _on_crt_toggled(enabled: bool) -> void:
	EventBus.ui_sfx_requested.emit(SFX_CONFIRM)
	EventBus.crt_toggled.emit(enabled)
	SaveManager.set_setting("video", "crt_pvm", enabled)
	SaveManager.save_settings()


func _on_crt_intensity_changed(val: float) -> void:
	GameManager.apply_crt_intensity(val)
	SaveManager.set_setting("video", "crt_intensity", val)
	SaveManager.save_settings()


func _play_move() -> void:
	if visible:
		EventBus.ui_sfx_requested.emit(SFX_MOVE)
