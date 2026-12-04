extends State


func enter(_prev_state: StringName) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	w.velocity = Vector2.ZERO
	w.hitbox.deactivate()
	EventBus.score_changed.emit(GameManager.score + 25)
	w.spawn_loot()
	w.queue_free()
