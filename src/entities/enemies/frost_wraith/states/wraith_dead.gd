extends State

const DISSOLVE_SEC: float = 0.26

var _elapsed: float = 0.0
var _done: bool = false


func enter(_prev_state: StringName) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	_elapsed = 0.0
	_done = false
	w.velocity = Vector2.ZERO
	w.hitbox.deactivate()
	w.hurtbox.set_deferred(&"monitoring", false)
	w.hurtbox.set_deferred(&"monitorable", false)
	w.collision_layer = 0
	w.collision_mask = 0
	w.set_anim_pose(&"dead", 0.0)
	w.apply_squash(1.28, 0.58)
	EventBus.score_changed.emit(GameManager.score + w.custom_score_reward)
	w.spawn_loot()
	if DisplayServer.get_name() == "headless":
		_done = true
		w.queue_free()


func physics_update(delta: float) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null or _done:
		return
	_elapsed += delta
	var p: float = clampf(_elapsed / DISSOLVE_SEC, 0.0, 1.0)
	w.modulate.a = 1.0 - p
	if _elapsed >= DISSOLVE_SEC:
		_done = true
		w.queue_free()
