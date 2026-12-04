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
	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	var core_mult: float = maxf(0.5, 1.0 + float(mods.get("core_pct", 0.0)))
	var gained_core: int = maxi(1, int(roundf(float(w.custom_score_reward) * core_mult)))
	EventBus.score_changed.emit(GameManager.score + gained_core)
	GameManager.progression.add_xp(w.xp_reward, GameManager.story_flags)
	if not w.elite_hunt_id.is_empty():
		EventBus.elite_defeated.emit(w.elite_hunt_id)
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
