class_name ArcherWatchState
extends State


func physics_update(_delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	e.velocity = Vector2.ZERO
	e.move_and_slide()
	if e.stagger_timer > 0.0:
		return
	var pl: Node2D = e.find_player()
	if pl != null and e.global_position.distance_to(pl.global_position) <= e.aggro_radius:
		transition_requested.emit(&"Kite")
