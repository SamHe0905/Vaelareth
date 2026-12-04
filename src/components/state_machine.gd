class_name StateMachine
extends Node

signal state_changed(prev_state: StringName, new_state: StringName)

@export var initial_state: State

var current_state: State = null
var _states: Dictionary[StringName, State] = {}


func _ready() -> void:
	_register_children()
	if initial_state != null:
		transition_to(StringName(initial_state.name))
	elif not _states.is_empty():
		var first_key: StringName = _states.keys()[0]
		transition_to(first_key)


func _process(delta: float) -> void:
	if current_state != null:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if current_state != null:
		current_state.handle_input(event)


func setup(target_actor: Node) -> void:
	if _states.is_empty():
		_register_children()
	for st: State in _states.values():
		st.actor = target_actor


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)


func transition_to(target_name: StringName) -> void:
	if not _states.has(target_name):
		push_warning("StateMachine: estado inexistente '%s'" % target_name)
		return
	var next_state: State = _states[target_name]
	if current_state == next_state:
		return
	var prev_name: StringName = &""
	if current_state != null:
		prev_name = StringName(current_state.name)
		current_state.exit()
	current_state = next_state
	current_state.enter(prev_name)
	state_changed.emit(prev_name, target_name)


func _register_children() -> void:
	for child: Node in get_children():
		if child is State:
			var st: State = child as State
			var key: StringName = StringName(st.name)
			if not _states.has(key):
				_states[key] = st
				if not st.transition_requested.is_connected(transition_to):
					st.transition_requested.connect(transition_to)
