class_name Act1HurtState
extends State

var _timer: float = 0.0
var _return_state: StringName = &"Idle"


func enter(prev_state: StringName) -> void:
	_timer = 0.22
	if prev_state != &"" and prev_state != &"Hurt" and prev_state != &"Dead":
		_return_state = prev_state
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null:
		e.velocity = e.pending_knockback
		e.pending_knockback = Vector2.ZERO
		e.hitbox.deactivate()
		if e.telegraph_overlay != null:
			e.telegraph_overlay.clear_telegraph()


func physics_update(delta: float) -> void:
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	e.velocity = e.velocity.move_toward(Vector2.ZERO, 420.0 * delta)
	e.move_and_slide()
	_timer -= delta
	if _timer <= 0.0:
		if e.state_machine != null and e.state_machine.has_state(_return_state):
			transition_requested.emit(_return_state)
		elif e.state_machine != null and e.state_machine.initial_state != null:
			transition_requested.emit(StringName(e.state_machine.initial_state.name))
