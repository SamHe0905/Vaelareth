class_name UiFocusGuard
extends Node

var _controls: Array[Control] = []
var _last_valid: Control = null
var _active: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.gui_focus_changed.connect(_on_gui_focus_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _controls.is_empty():
		return
	var is_nav: bool = (
		event.is_action_pressed(&"ui_up")
		or event.is_action_pressed(&"ui_down")
		or event.is_action_pressed(&"ui_left")
		or event.is_action_pressed(&"ui_right")
	)
	if not is_nav:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var owner_ctrl: Control = vp.gui_get_focus_owner()
	if owner_ctrl == null or not _is_usable(owner_ctrl):
		restore_focus()
		vp.set_input_as_handled()


func set_active(enabled: bool) -> void:
	_active = enabled


func bind_vertical_cycle(controls: Array[Control]) -> void:
	_controls.clear()
	for ctrl: Control in controls:
		if ctrl != null:
			_controls.append(ctrl)
	var usable: Array[Control] = _get_usable_controls()
	var count: int = usable.size()
	for i: int in range(count):
		var cur: Control = usable[i]
		var prev_ctrl: Control = usable[(i - 1 + count) % count]
		var next_ctrl: Control = usable[(i + 1) % count]
		cur.focus_mode = Control.FOCUS_ALL
		cur.focus_neighbor_top = cur.get_path_to(prev_ctrl)
		cur.focus_neighbor_bottom = cur.get_path_to(next_ctrl)
		cur.focus_previous = cur.get_path_to(prev_ctrl)
		cur.focus_next = cur.get_path_to(next_ctrl)
	if count > 0:
		_last_valid = usable[0]


func focus_first_deferred() -> void:
	var usable: Array[Control] = _get_usable_controls()
	if not usable.is_empty():
		_last_valid = usable[0]
		usable[0].grab_focus.call_deferred()


func restore_focus() -> void:
	if _last_valid != null and _is_usable(_last_valid):
		_last_valid.grab_focus.call_deferred()
		return
	focus_first_deferred()


func _on_gui_focus_changed(control: Control) -> void:
	if not _active:
		return
	if control != null and _controls.has(control) and _is_usable(control):
		_last_valid = control


func _get_usable_controls() -> Array[Control]:
	var result: Array[Control] = []
	for ctrl: Control in _controls:
		if _is_usable(ctrl):
			result.append(ctrl)
	return result


func _is_usable(ctrl: Control) -> bool:
	if not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
		return false
	if ctrl is BaseButton:
		return not (ctrl as BaseButton).disabled
	return true
