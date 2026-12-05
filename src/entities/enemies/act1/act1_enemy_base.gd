class_name Act1EnemyBase
extends CharacterBody2D

const SHADOW_TEX: Texture2D = preload("res://src/assets/sprites/entity_shadow.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_hit.wav")
const SFX_DEATH: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")

@export var max_hp_value: int = 56
@export var attack_damage: int = 12
@export var move_speed: float = 64.0
@export var aggro_radius: float = 160.0
@export var knockback_resist: float = 1.0
@export var xp_reward: int = 38
@export var score_reward: int = 28

var home_position: Vector2 = Vector2.ZERO
var target_player: Node2D = null
var pending_knockback: Vector2 = Vector2.ZERO
var stagger_timer: float = 0.0
var buff_timer: float = 0.0
var is_punishable: bool = false
var sprite: Sprite2D = null
var health_component: HealthComponent = null
var hitbox: HitboxComponent = null
var hurtbox: HurtboxComponent = null
var state_machine: StateMachine = null
var telegraph_overlay: EnemyTelegraphOverlay = null

var _slow_timer: float = 0.0
var _slow_factor: float = 0.0
var _mark_timer: float = 0.0
var _flash_mat: ShaderMaterial = null
var _flash_tween: Tween = null
var _hp_bg: ColorRect = null
var _hp_fill: ColorRect = null
var _anim_t: float = 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 4
	home_position = global_position
	_build_common_nodes()
	_setup_specific_fsm()
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	if state_machine != null:
		state_machine.setup(self)
		if state_machine.current_state == null and state_machine.initial_state != null:
			state_machine.transition_to(StringName(state_machine.initial_state.name))


func _physics_process(delta: float) -> void:
	_anim_t += delta
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer <= 0.0:
			_slow_factor = 0.0
	if _mark_timer > 0.0:
		_mark_timer = maxf(0.0, _mark_timer - delta)
	if buff_timer > 0.0:
		buff_timer = maxf(0.0, buff_timer - delta)
		if buff_timer <= 0.0 and _flash_mat != null:
			_flash_mat.set_shader_parameter(&"aura_amount", 0.0)
	if stagger_timer > 0.0:
		stagger_timer = maxf(0.0, stagger_timer - delta)
		if sprite != null:
			sprite.modulate = Color(1.0, 0.92, 0.45, 1.0)
		if stagger_timer <= 0.0:
			if sprite != null:
				sprite.modulate = Color.WHITE
			if telegraph_overlay != null:
				telegraph_overlay.set_staggered(false)
	if sprite != null and not health_component.is_dead:
		var spd_len: float = velocity.length()
		var is_tele: bool = telegraph_overlay != null and telegraph_overlay.active
		if is_tele:
			var shake_x: float = sin(_anim_t * 48.0) * 1.4
			var prog: float = telegraph_overlay.progress
			sprite.position = Vector2(shake_x, -1.5 * prog)
			sprite.rotation = lerpf(sprite.rotation, 0.0, 0.25)
			sprite.scale = Vector2(1.0 - 0.08 * prog, 1.0 + 0.12 * prog)
		elif spd_len > 8.0:
			var step_wave: float = absf(sin(_anim_t * 11.0))
			sprite.position = Vector2(0.0, -step_wave * 3.0)
			var lean: float = clampf(velocity.x / 180.0, -0.14, 0.14)
			sprite.rotation = lerpf(sprite.rotation, lean, 0.22)
			var sc_y: float = 1.0 + (step_wave - 0.5) * 0.08
			sprite.scale = Vector2(1.0 / sc_y, sc_y)
		else:
			var breath: float = sin(_anim_t * 4.2)
			sprite.position = Vector2(0.0, breath * 1.2)
			sprite.rotation = lerpf(sprite.rotation, 0.0, 0.2)
			if not is_punishable:
				sprite.scale = Vector2(1.0 - breath * 0.025, 1.0 + breath * 0.03)


func get_effective_speed() -> float:
	var spd: float = move_speed * (1.0 - clampf(_slow_factor, 0.0, 0.65))
	if buff_timer > 0.0:
		spd *= 1.35
	return spd


func get_effective_damage() -> int:
	var dmg: float = float(attack_damage)
	if GameManager.ng_plus_cycle > 0:
		dmg *= 1.0 + float(GameManager.ng_plus_cycle) * 0.20
	if buff_timer > 0.0:
		dmg *= 1.25
	return maxi(1, int(roundf(dmg)))


func find_player() -> Node2D:
	if target_player != null and is_instance_valid(target_player):
		return target_player
	var players: Array[Node] = get_tree().get_nodes_in_group(&"player")
	if not players.is_empty() and players[0] is Node2D:
		target_player = players[0] as Node2D
	return target_player


func apply_slow(factor: float, duration: float) -> void:
	_slow_factor = maxf(_slow_factor, clampf(factor, 0.0, 0.65))
	_slow_timer = maxf(_slow_timer, duration)


func apply_mark(duration: float) -> void:
	_mark_timer = maxf(_mark_timer, duration)


func is_marked() -> bool:
	return _mark_timer > 0.0


func apply_stagger(duration: float = 1.9) -> void:
	if health_component.is_dead:
		return
	stagger_timer = maxf(stagger_timer, duration)
	hitbox.deactivate()
	if telegraph_overlay != null:
		telegraph_overlay.clear_telegraph()
		telegraph_overlay.set_staggered(true)
	EventBus.damage_number_requested.emit(
		global_position + Vector2(0.0, -28.0), "STAGGER!", Color(1.0, 0.90, 0.30, 1.0), true
	)


func apply_support_buff(duration: float = 6.0, heal_amt: int = 12) -> void:
	if health_component.is_dead:
		return
	buff_timer = maxf(buff_timer, duration)
	health_component.heal(heal_amt)
	_update_mini_hp()
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_color", Color(1.0, 0.80, 0.28, 1.0))
		_flash_mat.set_shader_parameter(&"aura_amount", 0.62)
	EventBus.impact_ring_requested.emit(
		global_position + Vector2(0.0, -14.0), Color(0.88, 0.52, 1.0, 1.0), 1.1
	)


func receive_skill_damage(raw_dmg: int, kb: Vector2) -> bool:
	var final_dmg: int = raw_dmg
	if _mark_timer > 0.0:
		final_dmg = int(roundf(float(final_dmg) * 1.15))
	return health_component.take_damage(final_dmg, kb)


func spawn_loot() -> void:
	if get_parent() == null:
		return
	var shard: Node2D = SHARD_SCENE.instantiate() as Node2D
	if shard != null:
		shard.global_position = global_position
		get_parent().call_deferred(&"add_child", shard)


func _get_enemy_texture() -> Texture2D:
	return null


func _setup_specific_fsm() -> void:
	pass


func _build_common_nodes() -> void:
	var body_cs: CollisionShape2D = CollisionShape2D.new()
	var body_sh: CircleShape2D = CircleShape2D.new()
	body_sh.radius = 7.0
	body_cs.shape = body_sh
	add_child(body_cs)

	var shadow: Sprite2D = Sprite2D.new()
	shadow.name = "GroundShadow"
	shadow.texture = SHADOW_TEX
	shadow.position = Vector2(0.0, 1.0)
	shadow.z_index = -1
	add_child(shadow)

	sprite = Sprite2D.new()
	sprite.texture = _get_enemy_texture()
	sprite.offset = Vector2(0.0, -22.0)
	add_child(sprite)

	_flash_mat = ShaderMaterial.new()
	_flash_mat.resource_local_to_scene = true
	_flash_mat.shader = FLASH_SHADER
	sprite.material = _flash_mat

	health_component = HealthComponent.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	var st: EntityStats = EntityStats.new()
	var ng_hp: float = 1.0 + float(GameManager.ng_plus_cycle) * 0.35
	st.max_hp = int(roundf(float(max_hp_value) * ng_hp))
	st.attack_damage = get_effective_damage()
	st.move_speed = move_speed
	st.invuln_duration = 0.14
	health_component.apply_stats(st, false)
	health_component.damage_modifier = _modify_taken_damage

	hitbox = HitboxComponent.new()
	hitbox.name = "HitboxComponent"
	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.one_shot_per_activation = false
	var hb_cs: CollisionShape2D = CollisionShape2D.new()
	var hb_sh: CircleShape2D = CircleShape2D.new()
	hb_sh.radius = 12.0
	hb_cs.shape = hb_sh
	hb_cs.position = Vector2(0.0, -12.0)
	hitbox.add_child(hb_cs)
	add_child(hitbox)
	hitbox.deactivate()

	hurtbox = HurtboxComponent.new()
	hurtbox.name = "HurtboxComponent"
	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 8
	hurtbox.health_component = health_component
	var hu_cs: CollisionShape2D = CollisionShape2D.new()
	var hu_sh: CircleShape2D = CircleShape2D.new()
	hu_sh.radius = 13.0
	hu_cs.shape = hu_sh
	hu_cs.position = Vector2(0.0, -14.0)
	hurtbox.add_child(hu_cs)
	add_child(hurtbox)

	telegraph_overlay = EnemyTelegraphOverlay.new()
	add_child(telegraph_overlay)

	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.06, 0.08, 0.14, 0.88)
	_hp_bg.position = Vector2(-12.0, -44.0)
	_hp_bg.size = Vector2(24.0, 3.0)
	_hp_bg.visible = false
	add_child(_hp_bg)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.95, 0.42, 0.46, 1.0)
	_hp_fill.position = Vector2(1.0, 1.0)
	_hp_fill.size = Vector2(22.0, 1.0)
	_hp_bg.add_child(_hp_fill)

	state_machine = StateMachine.new()
	state_machine.name = "StateMachine"
	add_child(state_machine)


func _modify_taken_damage(raw: int) -> int:
	var mult: float = 1.0
	if stagger_timer > 0.0:
		mult += 0.50
	elif is_punishable:
		mult += 0.40
	if _mark_timer > 0.0:
		mult += 0.15
	return maxi(1, int(roundf(float(raw) * mult)))


func _update_mini_hp() -> void:
	if _hp_bg == null or _hp_fill == null:
		return
	_hp_bg.visible = health_component.current_hp < health_component.max_hp
	var r: float = float(health_component.current_hp) / float(maxi(1, health_component.max_hp))
	_hp_fill.size.x = maxf(0.0, roundf(22.0 * r))


func _on_damaged(amount: int, kb: Vector2) -> void:
	pending_knockback = kb * knockback_resist
	_update_mini_hp()
	EventBus.sfx_requested.emit(SFX_HIT, 0.06)
	var is_big: bool = amount >= 26 or stagger_timer > 0.0 or is_punishable
	var col: Color = Color(1.0, 0.86, 0.32, 1.0) if is_big else Color(0.96, 0.98, 1.0, 1.0)
	EventBus.damage_number_requested.emit(global_position, str(amount), col, is_big)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_color", Color.WHITE)
		_flash_mat.set_shader_parameter(&"flash_amount", 1.0)
		if _flash_tween != null and _flash_tween.is_valid():
			_flash_tween.kill()
		_flash_tween = create_tween()
		_flash_tween.tween_method(_set_flash, 1.0, 0.0, 0.14)
	if not health_component.is_dead and state_machine != null and knockback_resist >= 0.5:
		if state_machine.has_node("Hurt"):
			state_machine.transition_to(&"Hurt")


func _set_flash(v: float) -> void:
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", v)


func _on_died() -> void:
	hitbox.deactivate()
	if telegraph_overlay != null:
		telegraph_overlay.clear_telegraph()
		telegraph_overlay.set_staggered(false)
	EventBus.sfx_requested.emit(SFX_DEATH, 0.06)
	EventBus.hit_burst_requested.emit(
		global_position + Vector2(0.0, -12.0), Color(0.55, 0.92, 1.0, 1.0), 14
	)
	EventBus.score_changed.emit(GameManager.score + score_reward)
	GameManager.progression.add_xp(xp_reward, GameManager.story_flags)
	spawn_loot()
	if state_machine != null and state_machine.has_node("Dead"):
		state_machine.transition_to(&"Dead")
	else:
		queue_free()
