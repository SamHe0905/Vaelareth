extends State


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	p.velocity = Vector2.ZERO
	p.hitbox.deactivate()
	p.hide_slash_vfx()
	EventBus.player_died.emit()
