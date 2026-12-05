class_name Act1DeadState
extends State

var _timer: float = 0.0


func enter(_prev_state: StringName) -> void:
	_timer = 0.32
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null:
		e.velocity = Vector2.ZERO
		e.hitbox.deactivate()
		e.hurtbox.set_deferred(&"monitoring", false)
		e.hurtbox.set_deferred(&"monitorable", false)
		e.collision_layer = 0
		if e.telegraph_overlay != null:
			e.telegraph_overlay.clear_telegraph()
			e.telegraph_overlay.set_staggered(false)


func physics_update(delta: float) -> void:
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	_timer -= delta
	if e.sprite != null:
		e.sprite.modulate.a = maxf(0.0, _timer / 0.32)
	if _timer <= 0.0:
		e.queue_free()
