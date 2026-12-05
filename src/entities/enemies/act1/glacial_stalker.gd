class_name GlacialStalker
extends Act1EnemyBase

const TEX: Texture2D = preload("res://src/assets/sprites/enemy_stalker.png")


func _init() -> void:
	max_hp_value = 54
	attack_damage = 12
	move_speed = 76.0
	aggro_radius = 165.0
	knockback_resist = 1.0
	xp_reward = 40
	score_reward = 30


func _get_enemy_texture() -> Texture2D:
	return TEX


func _setup_specific_fsm() -> void:
	var patrol: StalkerPatrolState = StalkerPatrolState.new()
	patrol.name = "Patrol"
	var rush: StalkerRushState = StalkerRushState.new()
	rush.name = "Rush"
	var slash: StalkerSlashState = StalkerSlashState.new()
	slash.name = "Slash"
	var hurt: Act1HurtState = Act1HurtState.new()
	hurt.name = "Hurt"
	var dead: Act1DeadState = Act1DeadState.new()
	dead.name = "Dead"
	state_machine.add_child(patrol)
	state_machine.add_child(rush)
	state_machine.add_child(slash)
	state_machine.add_child(hurt)
	state_machine.add_child(dead)
	state_machine.initial_state = patrol
