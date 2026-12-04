extends State


func physics_update(delta: float) -> void:
	var w: FrostWraith = actor as FrostWraith
	if w == null:
		return
	if GameManager.current_state != GameManager.GameState.PLAYING or w.stagger_timer > 0.0:
		w.velocity = Vector2.ZERO
		return

	var player: Node2D = w.find_player()
	if player == null:
		transition_requested.emit(&"Patrol")
		return

	var diff: Vector2 = player.global_position - w.global_position
	var dist: float = diff.length()
	if dist > w.aggro_radius * 1.55:
		transition_requested.emit(&"Patrol")
		return

	var melee_range: float = 48.0 if w.archetype == FrostWraith.Archetype.HEAVY_SLAMMER else 40.0
	if w.archetype != FrostWraith.Archetype.RANGED_CASTER and dist <= melee_range:
		if w.attack_cooldown <= 0.0:
			transition_requested.emit(&"Attack")
			return

	w.set_anim_pose(&"chase", delta, dist < 44.0)
	w.tick_archetype_ability(delta, player, dist)
	var desired: Vector2 = diff.normalized() * w.get_move_speed()
	if w.archetype == FrostWraith.Archetype.RANGED_CASTER and dist < 82.0:
		desired = -diff.normalized() * (w.get_move_speed() * 0.55)
	w.velocity = w.velocity.move_toward(desired, 420.0 * delta)
	if absf(w.velocity.x) > 4.0:
		w.sprite.flip_h = w.velocity.x < 0.0
	w.move_and_slide()
