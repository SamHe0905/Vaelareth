class_name DestructibleCrate
extends StaticBody2D

const TEX: Texture2D = preload("res://src/assets/sprites/crate_sprite.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const SFX_BREAK: AudioStream = preload("res://src/assets/sfx/sfx_crate_break.wav")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")
const ELIXIR_SCENE: PackedScene = preload("res://src/world/healing_elixir_pickup.tscn")

@export var drop_elixir: bool = false

var _flash_mat: ShaderMaterial

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sprite.texture = TEX
	sprite.hframes = 1
	sprite.position = Vector2(0.0, -8.0)

	_flash_mat = ShaderMaterial.new()
	_flash_mat.resource_local_to_scene = true
	_flash_mat.shader = FLASH_SHADER
	sprite.material = _flash_mat

	health_component.fallback_max_hp = 22
	health_component.fallback_invuln_duration = 0.12
	health_component.max_hp = 22
	health_component.current_hp = 22
	health_component.invuln_duration = 0.12

	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 8
	hurtbox.health_component = health_component

	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)


func _on_damaged(_amount: int, _kb: Vector2) -> void:
	sprite.rotation = 0.08
	sprite.modulate = Color(0.86, 0.80, 0.78, 1.0)
	EventBus.sfx_requested.emit(SFX_BREAK, 0.12)
	EventBus.hit_burst_requested.emit(global_position, Color(0.66, 0.44, 0.28, 1.0), 6)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", 1.0)
		var tw: Tween = create_tween()
		tw.tween_method(_set_flash, 1.0, 0.0, 0.10)


func _set_flash(val: float) -> void:
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", val)


func _on_died() -> void:
	EventBus.sfx_requested.emit(SFX_BREAK, -0.05)
	EventBus.hit_burst_requested.emit(global_position, Color(0.72, 0.48, 0.30, 1.0), 12)
	if get_parent() != null:
		var drop_scene: PackedScene = ELIXIR_SCENE if drop_elixir else SHARD_SCENE
		var drop: Node2D = drop_scene.instantiate() as Node2D
		if drop != null:
			drop.global_position = global_position
			get_parent().call_deferred(&"add_child", drop)
	queue_free()
