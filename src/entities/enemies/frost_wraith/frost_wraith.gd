class_name FrostWraith
extends CharacterBody2D

const TEX: Texture2D = preload("res://src/assets/sprites/frost_wraith_sprite.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const STATS_RES: EntityStats = preload("res://src/data/frost_wraith_stats.tres")
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_hit.wav")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")

@export var aggro_radius: float = 126.0
@export var patrol_radius: float = 42.0

var custom_texture: Texture2D = null
var custom_max_hp: int = 0
var custom_damage: int = 0
var custom_speed: float = 0.0
var custom_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var custom_score_reward: int = 25

var home_position: Vector2 = Vector2.ZERO
var target_player: Node2D = null
var pending_knockback: Vector2 = Vector2.ZERO
var anim_timer: float = 0.0

var _flash_mat: ShaderMaterial
var _flash_tween: Tween
var _hp_bg: ColorRect
var _hp_fill: ColorRect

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
	if custom_max_hp > 0:
		health_component.max_hp = custom_max_hp
		health_component.set_current_hp(custom_max_hp)

	sprite.texture = custom_texture if custom_texture != null else TEX
	sprite.hframes = 1
	sprite.position = Vector2(0.0, -18.0)
	sprite.modulate = custom_tint
	_setup_flash_material()
	_build_mini_hp_bar()

	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.one_shot_per_activation = false
	hitbox.damage = custom_damage if custom_damage > 0 else STATS_RES.attack_damage
	hitbox.knockback_force = STATS_RES.knockback_force

	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 8
	hurtbox.health_component = health_component

	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	state_machine.setup(self)


func get_move_speed() -> float:
	return custom_speed if custom_speed > 0.0 else STATS_RES.move_speed


func configure_variant(
	tex: Texture2D, max_hp_val: int, dmg_val: int, spd_val: float, tint: Color = Color.WHITE
) -> void:
	custom_texture = tex
	custom_max_hp = max_hp_val
	custom_damage = dmg_val
	custom_speed = spd_val
	custom_tint = tint


func update_hover(delta: float, chasing: bool) -> void:
	anim_timer += delta
	var freq: float = 5.5 if chasing else 3.2
	sprite.position.y = -18.0 + sin(anim_timer * freq) * 2.5
	sprite.rotation = (0.08 if not sprite.flip_h else -0.08) if chasing else 0.0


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


func _build_mini_hp_bar() -> void:
	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.06, 0.08, 0.14, 0.85)
	_hp_bg.position = Vector2(-11.0, -40.0)
	_hp_bg.size = Vector2(22.0, 3.0)
	_hp_bg.visible = false
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.35, 0.88, 1.0, 1.0)
	_hp_fill.position = Vector2(1.0, 1.0)
	_hp_fill.size = Vector2(20.0, 1.0)
	_hp_bg.add_child(_hp_fill)


func _update_mini_hp() -> void:
	if _hp_bg == null or _hp_fill == null:
		return
	_hp_bg.visible = health_component.current_hp < health_component.max_hp
	var ratio: float = float(health_component.current_hp) / float(maxi(1, health_component.max_hp))
	_hp_fill.size.x = maxf(0.0, roundf(20.0 * ratio))


func _setup_flash_material() -> void:
	_flash_mat = ShaderMaterial.new()
	_flash_mat.resource_local_to_scene = true
	_flash_mat.shader = FLASH_SHADER
	sprite.material = _flash_mat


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
	pending_knockback = knockback
	_update_mini_hp()
	EventBus.sfx_requested.emit(SFX_HIT, 0.08)
	var is_big: bool = amount >= 28
	var col: Color = Color(1.0, 0.86, 0.32, 1.0) if is_big else Color(0.95, 0.98, 1.0, 1.0)
	EventBus.damage_number_requested.emit(global_position, str(amount), col, is_big)
	_trigger_flash()
	if not health_component.is_dead:
		state_machine.transition_to(&"Hurt")


func _on_died() -> void:
	EventBus.hit_burst_requested.emit(
		global_position + Vector2(0.0, -10.0), Color(0.55, 0.92, 1.0), 14
	)
	state_machine.transition_to(&"Dead")
