extends State

const HURT_TIME: float = 0.22

var _elapsed: float = 0.0


func enter(_prev_state: StringName) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	_elapsed = 0.0
	w.hitbox.deactivate()
	w.clear_telegraph()
	w.velocity = w.pending_knockback
	w.set_anim_pose(&"hurt", 0.0)


func physics_update(delta: float) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	_elapsed += delta
	w.set_anim_pose(&"hurt", delta)
	w.velocity = w.velocity.move_toward(Vector2.ZERO, 380.0 * delta)
	w.move_and_slide()
	if _elapsed >= HURT_TIME:
		transition_requested.emit(&"Chase")
