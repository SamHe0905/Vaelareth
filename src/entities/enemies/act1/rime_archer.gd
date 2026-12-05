class_name RimeArcher
extends Act1EnemyBase

const TEX: Texture2D = preload("res://src/assets/sprites/enemy_archer.png")


func _init() -> void:
	max_hp_value = 44
	attack_damage = 13
	move_speed = 72.0
	aggro_radius = 215.0
	knockback_resist = 1.15
	xp_reward = 44
	score_reward = 32


func _get_enemy_texture() -> Texture2D:
	return TEX


func _setup_specific_fsm() -> void:
	var watch: ArcherWatchState = ArcherWatchState.new()
	watch.name = "Watch"
	var kite: ArcherKiteState = ArcherKiteState.new()
	kite.name = "Kite"
	var retreat: ArcherRetreatState = ArcherRetreatState.new()
	retreat.name = "Retreat"
	var shoot: ArcherShootState = ArcherShootState.new()
	shoot.name = "AimShoot"
	var hurt: Act1HurtState = Act1HurtState.new()
	hurt.name = "Hurt"
	var dead: Act1DeadState = Act1DeadState.new()
	dead.name = "Dead"
	state_machine.add_child(watch)
	state_machine.add_child(kite)
	state_machine.add_child(retreat)
	state_machine.add_child(shoot)
	state_machine.add_child(hurt)
	state_machine.add_child(dead)
	state_machine.initial_state = watch
