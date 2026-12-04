class_name FrostWraith
extends CharacterBody2D

enum Archetype { CHASER, RANGED_CASTER, HEAVY_SLAMMER, BLINK_ASSASSIN, ELITE_CAPTAIN }

const TEX_DEFAULT: Texture2D = preload("res://src/assets/sprites/frost_wraith_anim.png")
const SHADOW_TEX: Texture2D = preload("res://src/assets/sprites/entity_shadow.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const STATS_RES: EntityStats = preload("res://src/data/frost_wraith_stats.tres")
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_hit.wav")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")
const BOLT_SCENE: PackedScene = preload("res://src/entities/enemies/kravok_veyr/frost_bolt.tscn")
const STRIKE_SCENE: PackedScene = preload(
	"res://src/entities/enemies/kravok_veyr/glacial_strike.tscn"
)

const ANIM_MAP: Dictionary = {
	"frost_wraith_sprite.png": "res://src/assets/sprites/frost_wraith_anim.png",
	"desert_automaton_sprite.png": "res://src/assets/sprites/desert_automaton_anim.png",
	"spore_wraith_sprite.png": "res://src/assets/sprites/spore_wraith_anim.png",
	"eclipse_zealot_sprite.png": "res://src/assets/sprites/eclipse_zealot_anim.png",
	"ash_warden_sprite.png": "res://src/assets/sprites/ash_warden_anim.png",
}

const BASE_SPRITE_OFFSET_Y: float = -22.0

@export var aggro_radius: float = 126.0
@export var patrol_radius: float = 42.0

var archetype: Archetype = Archetype.CHASER
var elite_hunt_id: String = ""
var custom_texture: Texture2D = null
var custom_max_hp: int = 0
var custom_damage: int = 0
var custom_speed: float = 0.0
var custom_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var custom_score_reward: int = 25
var xp_reward: int = 34

var home_position: Vector2 = Vector2.ZERO
var target_player: Node2D = null
var pending_knockback: Vector2 = Vector2.ZERO
var anim_timer: float = 0.0
var stagger_timer: float = 0.0
var attack_cooldown: float = 0.4
var telegraph_overlay: EnemyTelegraphOverlay = null

var _shadow_sprite: Sprite2D
var _flash_mat: ShaderMaterial
var _flash_tween: Tween
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _visual_scale: Vector2 = Vector2.ONE
var _target_scale: Vector2 = Vector2.ONE
var _visual_rot: float = 0.0
var _target_rot: float = 0.0
var _is_floating_enemy: bool = true
var _slow_timer: float = 0.0
var _slow_factor: float = 0.0
var _mark_timer: float = 0.0
var _special_cd: float = 2.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var state_machine: StateMachine = $StateMachine


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 4
	home_position = global_position
	health_component.apply_stats(STATS_RES, false)
	var base_hp: int = custom_max_hp if custom_max_hp > 0 else health_component.max_hp
	if GameManager.ng_plus_cycle > 0:
		base_hp = int(roundf(float(base_hp) * (1.0 + float(GameManager.ng_plus_cycle) * 0.35)))
	health_component.max_hp = base_hp
	health_component.set_current_hp(base_hp)

	_build_ground_shadow()
	var resolved_tex: Texture2D = _resolve_anim_texture(custom_texture)
	sprite.texture = resolved_tex
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.position = Vector2.ZERO
	sprite.offset = Vector2(0.0, BASE_SPRITE_OFFSET_Y)
	sprite.modulate = custom_tint
	if archetype == Archetype.ELITE_CAPTAIN:
		scale = Vector2(1.22, 1.22)
		aggro_radius = 156.0
	_setup_flash_material()
	_build_mini_hp_bar()
	telegraph_overlay = EnemyTelegraphOverlay.new()
	add_child(telegraph_overlay)

	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.one_shot_per_activation = false
	hitbox.damage = get_attack_damage()
	hitbox.knockback_force = STATS_RES.knockback_force
	hitbox.deactivate()

	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 8
	hurtbox.health_component = health_component

	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	state_machine.setup(self)


func _physics_process(delta: float) -> void:
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer <= 0.0:
			_slow_factor = 0.0
	if _mark_timer > 0.0:
		_mark_timer = maxf(0.0, _mark_timer - delta)
	if attack_cooldown > 0.0:
		attack_cooldown = maxf(0.0, attack_cooldown - delta)
	if stagger_timer > 0.0:
		stagger_timer = maxf(0.0, stagger_timer - delta)
		sprite.modulate = Color(1.0, 0.92, 0.48, 1.0)
		if stagger_timer <= 0.0:
			sprite.modulate = custom_tint
			if telegraph_overlay != null:
				telegraph_overlay.set_staggered(false)
	var spring_t: float = 1.0 - exp(-18.0 * delta)
	_visual_scale = _visual_scale.lerp(_target_scale, spring_t)
	_visual_rot = lerpf(_visual_rot, _target_rot, spring_t)
	sprite.scale = _visual_scale
	sprite.rotation = _visual_rot


func get_move_speed() -> float:
	var base_spd: float = custom_speed if custom_speed > 0.0 else STATS_RES.move_speed
	return base_spd * (1.0 - clampf(_slow_factor, 0.0, 0.70))


func get_attack_damage() -> int:
	var base_dmg: int = custom_damage if custom_damage > 0 else STATS_RES.attack_damage
	if GameManager.ng_plus_cycle > 0:
		base_dmg = int(roundf(float(base_dmg) * (1.0 + float(GameManager.ng_plus_cycle) * 0.20)))
	return base_dmg


func apply_stagger(duration: float = 1.8) -> void:
	if health_component.is_dead:
		return
	stagger_timer = maxf(stagger_timer, duration)
	hitbox.deactivate()
	clear_telegraph()
	if telegraph_overlay != null:
		telegraph_overlay.set_staggered(true)
	EventBus.damage_number_requested.emit(
		global_position + Vector2(0.0, -28.0), "STAGGER!", Color(1.0, 0.90, 0.32, 1.0), true
	)


func clear_telegraph() -> void:
	if telegraph_overlay != null:
		telegraph_overlay.clear_telegraph()


func configure_variant(
	tex: Texture2D, max_hp_val: int, dmg_val: int, spd_val: float, tint: Color = Color.WHITE
) -> void:
	custom_texture = tex
	custom_max_hp = max_hp_val
	custom_damage = dmg_val
	custom_speed = spd_val
	custom_tint = tint
	xp_reward = maxi(26, int(roundf(float(max_hp_val) * 0.65)))


func configure_archetype(
	arch: Archetype, xp_val: int = 40, score_val: int = 30, hunt_id: String = ""
) -> void:
	archetype = arch
	xp_reward = xp_val
	custom_score_reward = score_val
	elite_hunt_id = hunt_id


func apply_slow(factor: float, duration: float) -> void:
	_slow_factor = maxf(_slow_factor, clampf(factor, 0.0, 0.65))
	_slow_timer = maxf(_slow_timer, duration)


func apply_mark(duration: float) -> void:
	_mark_timer = maxf(_mark_timer, duration)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_color", Color(0.45, 0.96, 1.0, 1.0))
		_flash_mat.set_shader_parameter(&"aura_amount", 0.55)


func is_marked() -> bool:
	return _mark_timer > 0.0


func receive_skill_damage(raw_dmg: int, kb: Vector2) -> bool:
	var final_dmg: int = raw_dmg
	if _mark_timer > 0.0:
		final_dmg = int(roundf(float(final_dmg) * 1.15))
	if archetype == Archetype.ELITE_CAPTAIN:
		var mods: Dictionary = GameManager.progression.get_combat_modifiers()
		final_dmg = int(roundf(float(final_dmg) * (1.0 + float(mods.get("boss_dmg_pct", 0.0)))))
	return health_component.take_damage(final_dmg, kb)


func tick_archetype_ability(delta: float, player: Node2D, dist: float) -> void:
	if archetype == Archetype.CHASER or get_parent() == null:
		return
	_special_cd -= delta
	if _special_cd > 0.0:
		return
	if archetype == Archetype.RANGED_CASTER and dist <= 150.0:
		_special_cd = 2.6
		_fire_bolt(player, 112.0)
	elif archetype == Archetype.HEAVY_SLAMMER and dist <= 78.0:
		_special_cd = 3.2
		_spawn_slam(player)
	elif archetype == Archetype.BLINK_ASSASSIN and dist <= 120.0:
		_special_cd = 2.8
		var dir: Vector2 = (player.global_position - global_position).normalized()
		velocity = dir * (get_move_speed() * 2.4)
		_trigger_flash()
	elif archetype == Archetype.ELITE_CAPTAIN and dist <= 165.0:
		_special_cd = 2.4
		if dist > 72.0:
			_fire_bolt(player, 128.0)
		else:
			_spawn_slam(player)


func apply_squash(sx: float, sy: float) -> void:
	_visual_scale = Vector2(sx, sy)
	sprite.scale = _visual_scale


func set_anim_pose(mode: StringName, delta: float, close_to_player: bool = false) -> void:
	anim_timer += delta
	_target_scale = Vector2.ONE
	_target_rot = 0.0
	if mode == &"hurt":
		sprite.position = Vector2.ZERO
		_target_rot = -0.18 if not sprite.flip_h else 0.18
		_target_scale = Vector2(1.16, 0.84)
		return
	if mode == &"dead":
		_target_scale = Vector2(1.26, 0.55)
		return

	var chasing: bool = (mode == &"chase")
	var freq: float = 7.2 if chasing else 4.0
	if _is_floating_enemy:
		var hover: float = sin(anim_timer * freq)
		sprite.position = Vector2(0.0, -3.5 + hover * 2.2)
		_target_rot = (0.08 if not sprite.flip_h else -0.08) if chasing else hover * 0.03
		if chasing and close_to_player:
			_target_scale = Vector2(0.92, 1.08)
		if _shadow_sprite != null:
			var sh_s: float = 0.96 - hover * 0.08
			_shadow_sprite.scale = Vector2(sh_s, sh_s)
	else:
		var s: float = sin(anim_timer * freq)
		var lift: float = absf(s)
		sprite.position = Vector2(0.0, -lift * (1.8 if chasing else 1.1))
		_target_rot = s * (0.065 if chasing else 0.04)
		if chasing and close_to_player:
			_target_scale = Vector2(0.94, 1.08)
		if _shadow_sprite != null:
			var sh_s: float = 1.04 - lift * 0.10
			_shadow_sprite.scale = Vector2(sh_s, sh_s)


func update_hover(delta: float, chasing: bool) -> void:
	set_anim_pose(&"chase" if chasing else &"patrol", delta, false)


func find_player() -> Node2D:
	if target_player != null and is_instance_valid(target_player):
		return target_player
	var players: Array[Node] = get_tree().get_nodes_in_group(&"player")
	if not players.is_empty() and players[0] is Node2D:
		target_player = players[0] as Node2D
	return target_player


func spawn_loot() -> void:
	if get_parent() == null:
		return
	var shard: Node2D = SHARD_SCENE.instantiate() as Node2D
	if shard != null:
		shard.global_position = global_position
		get_parent().call_deferred(&"add_child", shard)


func _fire_bolt(player: Node2D, spd: float) -> void:
	var bolt: FrostBolt = BOLT_SCENE.instantiate() as FrostBolt
	if bolt == null:
		return
	bolt.global_position = global_position + Vector2(0.0, -10.0)
	bolt.direction = (player.global_position - bolt.global_position).normalized()
	bolt.speed = spd
	bolt.modulate = custom_tint
	get_parent().add_child(bolt)


func _spawn_slam(player: Node2D) -> void:
	var strike: GlacialStrike = STRIKE_SCENE.instantiate() as GlacialStrike
	if strike == null:
		return
	strike.global_position = player.global_position
	strike.modulate = custom_tint
	get_parent().add_child(strike)


func _resolve_anim_texture(tex: Texture2D) -> Texture2D:
	if tex == null:
		_is_floating_enemy = true
		return TEX_DEFAULT
	var base: String = tex.resource_path.get_file()
	_is_floating_enemy = (base == "frost_wraith_sprite.png" or base == "spore_wraith_sprite.png")
	if ANIM_MAP.has(base):
		var anim_path: String = str(ANIM_MAP[base])
		if ResourceLoader.exists(anim_path):
			var loaded: Texture2D = load(anim_path) as Texture2D
			if loaded != null:
				return loaded
	return tex


func _build_ground_shadow() -> void:
	_shadow_sprite = Sprite2D.new()
	_shadow_sprite.name = "GroundShadow"
	_shadow_sprite.texture = SHADOW_TEX
	_shadow_sprite.position = Vector2(0.0, 1.0)
	_shadow_sprite.z_index = -1
	add_child(_shadow_sprite)


func _build_mini_hp_bar() -> void:
	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.06, 0.08, 0.14, 0.88)
	_hp_bg.position = Vector2(-11.0, -44.0)
	_hp_bg.size = Vector2(22.0, 3.0)
	_hp_bg.visible = (archetype == Archetype.ELITE_CAPTAIN)
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = (
		Color(1.0, 0.78, 0.28, 1.0)
		if archetype == Archetype.ELITE_CAPTAIN
		else Color(0.35, 0.88, 1.0, 1.0)
	)
	_hp_fill.position = Vector2(1.0, 1.0)
	_hp_fill.size = Vector2(20.0, 1.0)
	_hp_bg.add_child(_hp_fill)


func _update_mini_hp() -> void:
	if _hp_bg == null or _hp_fill == null:
		return
	_hp_bg.visible = (
		archetype == Archetype.ELITE_CAPTAIN
		or health_component.current_hp < health_component.max_hp
	)
	var ratio: float = float(health_component.current_hp) / float(maxi(1, health_component.max_hp))
	_hp_fill.size.x = maxf(0.0, roundf(20.0 * ratio))


func _setup_flash_material() -> void:
	_flash_mat = ShaderMaterial.new()
	_flash_mat.resource_local_to_scene = true
	_flash_mat.shader = FLASH_SHADER
	sprite.material = _flash_mat
	if archetype == Archetype.ELITE_CAPTAIN:
		_flash_mat.set_shader_parameter(&"aura_color", Color(1.0, 0.72, 0.26, 1.0))
		_flash_mat.set_shader_parameter(&"aura_amount", 0.50)


func _trigger_flash() -> void:
	if _flash_mat == null:
		return
	_flash_mat.set_shader_parameter(&"flash_color", Color(1.0, 1.0, 1.0, 1.0))
	_flash_mat.set_shader_parameter(&"flash_amount", 1.0)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, 0.14)


func _set_flash(val: float) -> void:
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", val)


func _on_damaged(amount: int, knockback: Vector2) -> void:
	if stagger_timer > 0.0 and not health_component.is_dead:
		var st_bonus: int = maxi(1, int(roundf(float(amount) * 0.50)))
		health_component.set_current_hp(maxi(1, health_component.current_hp - st_bonus))
	elif _mark_timer > 0.0 and not health_component.is_dead:
		var bonus: int = maxi(1, int(roundf(float(amount) * 0.15)))
		health_component.set_current_hp(maxi(1, health_component.current_hp - bonus))
	var kb_mult: float = 0.45 if archetype == Archetype.HEAVY_SLAMMER else 1.0
	pending_knockback = knockback * kb_mult
	_update_mini_hp()
	apply_squash(1.22, 0.78)
	EventBus.sfx_requested.emit(SFX_HIT, 0.08)
	var is_big: bool = amount >= 28
	var col: Color = Color(1.0, 0.86, 0.32, 1.0) if is_big else Color(0.95, 0.98, 1.0, 1.0)
	EventBus.damage_number_requested.emit(global_position, str(amount), col, is_big)
	_trigger_flash()
	if not health_component.is_dead:
		state_machine.transition_to(&"Hurt")


func _on_died() -> void:
	EventBus.hit_burst_requested.emit(
		global_position + Vector2(0.0, -12.0), Color(0.55, 0.92, 1.0), 14
	)
	EventBus.impact_ring_requested.emit(
		global_position + Vector2(0.0, -12.0), Color(0.55, 0.94, 1.0), 1.15
	)
	state_machine.transition_to(&"Dead")
