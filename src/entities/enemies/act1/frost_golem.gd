class_name FrostGolem
extends Act1EnemyBase

const TEX: Texture2D = preload("res://src/assets/sprites/enemy_golem.png")


func _init() -> void:
	max_hp_value = 132
	attack_damage = 22
	move_speed = 34.0
	aggro_radius = 165.0
	knockback_resist = 0.22
	xp_reward = 74
	score_reward = 56


func _get_enemy_texture() -> Texture2D:
	return TEX


func _setup_specific_fsm() -> void:
	var guard: GolemGuardState = GolemGuardState.new()
	guard.name = "Guard"
	var march: GolemMarchState = GolemMarchState.new()
	march.name = "March"
	var slam: GolemSlamState = GolemSlamState.new()
	slam.name = "Slam"
	var punish: GolemPunishState = GolemPunishState.new()
	punish.name = "PunishWindow"
	var hurt: Act1HurtState = Act1HurtState.new()
	hurt.name = "Hurt"
	var dead: Act1DeadState = Act1DeadState.new()
	dead.name = "Dead"
	state_machine.add_child(guard)
	state_machine.add_child(march)
	state_machine.add_child(slam)
	state_machine.add_child(punish)
	state_machine.add_child(hurt)
	state_machine.add_child(dead)
	state_machine.initial_state = guard
