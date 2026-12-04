class_name FrostWraith
extends CharacterBody2D

const SHEET: Texture2D = preload("res://src/assets/sprites/frost_wraith_sheet.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const STATS_RES: EntityStats = preload("res://src/data/frost_wraith_stats.tres")
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_hit.wav")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")

@export var aggro_radius: float = 118.0
@export var patrol_radius: float = 42.0

var home_position: Vector2 = Vector2.ZERO
var target_player: Node2D = null
var pending_knockback: Vector2 = Vector2.ZERO
var anim_timer: float = 0.0

var _flash_mat: ShaderMaterial
var _flash_tween: Tween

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

	sprite.texture = SHEET
	sprite.hframes = 4
	sprite.frame = 0
	_setup_flash_material()

	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.one_shot_per_activation = false
	hitbox.damage = STATS_RES.attack_damage
	hitbox.knockback_force = STATS_RES.knockback_force

	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 8
	hurtbox.health_component = health_component

	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	state_machine.setup(self)


func get_move_speed() -> float:
	return STATS_RES.move_speed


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


func _on_damaged(_amount: int, knockback: Vector2) -> void:
	pending_knockback = knockback
	EventBus.sfx_requested.emit(SFX_HIT, 0.08)
	_trigger_flash()
	if not health_component.is_dead:
		state_machine.transition_to(&"Hurt")


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
