extends State

const HURT_DURATION: float = 0.18

var _elapsed: float = 0.0


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed = 0.0
	p.velocity = p.pending_knockback
	p.hitbox.deactivate()
	p.hide_slash_vfx()


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed += delta
	p.velocity = p.velocity.move_toward(Vector2.ZERO, 420.0 * delta)
	p.move_and_slide()
	if _elapsed >= HURT_DURATION:
		transition_requested.emit(&"Idle")
