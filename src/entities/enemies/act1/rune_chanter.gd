class_name RuneChanter
extends Act1EnemyBase

const TEX: Texture2D = preload("res://src/assets/sprites/enemy_chanter.png")


func _init() -> void:
	max_hp_value = 46
	attack_damage = 10
	move_speed = 64.0
	aggro_radius = 205.0
	knockback_resist = 1.05
	xp_reward = 52
	score_reward = 40


func _get_enemy_texture() -> Texture2D:
	return TEX


func _setup_specific_fsm() -> void:
	var orbit: ChanterOrbitState = ChanterOrbitState.new()
	orbit.name = "Orbit"
	var buff: ChanterBuffState = ChanterBuffState.new()
	buff.name = "ChantBuff"
	var flee: ChanterFleeState = ChanterFleeState.new()
	flee.name = "Flee"
	var hurt: Act1HurtState = Act1HurtState.new()
	hurt.name = "Hurt"
	var dead: Act1DeadState = Act1DeadState.new()
	dead.name = "Dead"
	state_machine.add_child(orbit)
	state_machine.add_child(buff)
	state_machine.add_child(flee)
	state_machine.add_child(hurt)
	state_machine.add_child(dead)
	state_machine.initial_state = orbit
