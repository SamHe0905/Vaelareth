class_name KravokVeyr
extends Node2D

const TEX_DRAGON: Texture2D = preload("res://src/assets/sprites/kravok_boss.png")
const TEX_SHADOW: Texture2D = preload("res://src/assets/sprites/kravok_shadow.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const STATS_RES: EntityStats = preload("res://src/data/kravok_veyr_stats.tres")
const BOLT_SCENE: PackedScene = preload("res://src/entities/enemies/kravok_veyr/frost_bolt.tscn")
const STRIKE_SCENE: PackedScene = preload(
	"res://src/entities/enemies/kravok_veyr/glacial_strike.tscn"
)
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_hit.wav")
const SFX_ROAR: AudioStream = preload("res://src/assets/sfx/sfx_dragon_roar.wav")

var anchor_pos: Vector2 = Vector2.ZERO
var phase: int = 1
var _time: float = 0.0
var _attack_timer: float = 2.2
var _strike_timer: float = 3.2
var _swoop_timer: float = 0.0
var _swoop_target: Vector2 = Vector2.ZERO
var _flash_mat: ShaderMaterial
var _flash_tween: Tween
var _repelled: bool = false

@onready var shadow_sprite: Sprite2D = $Shadow
@onready var rig: Node2D = $Rig
@onready var body_sprite: Sprite2D = $Rig/Body
@onready var health_component: HealthComponent = $HealthComponent
@onready var hitbox: HitboxComponent = $Rig/HitboxComponent
@onready var hurtbox: HurtboxComponent = $Rig/HurtboxComponent


func _ready() -> void:
	anchor_pos = global_position
	health_component.apply_stats(STATS_RES, false)

	shadow_sprite.texture = TEX_SHADOW
	shadow_sprite.scale = Vector2(1.45, 1.15)
	shadow_sprite.position = Vector2(0.0, 26.0)

	body_sprite.texture = TEX_DRAGON
	body_sprite.position = Vector2(0.0, -10.0)
	for extra_name: String in ["Tail", "WingLeft", "WingRight", "Head"]:
		var extra: Node = rig.get_node_or_null(extra_name)
		if extra is Sprite2D:
			(extra as Sprite2D).visible = false

	_setup_flash_material()

	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.one_shot_per_activation = false
	hitbox.damage = STATS_RES.attack_damage
	hitbox.knockback_force = STATS_RES.knockback_force

	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 8
	hurtbox.health_component = health_component

	health_component.health_changed.connect(_on_health_changed)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)

	AudioManager.duck_music_for_voice(-5.0, 0.7)
	EventBus.sfx_requested.emit(SFX_ROAR, 0.0)
	EventBus.camera_shake_requested.emit(5.0, 0.4)
	EventBus.boss_encounter_started.emit(STATS_RES.display_name, health_component.max_hp)


func _physics_process(delta: float) -> void:
	_time += delta
	var wing_freq: float = 6.2 if phase >= 2 else 3.8
	var pulse: float = sin(_time * wing_freq)
	body_sprite.scale = Vector2(1.0 + pulse * 0.045, 1.0 - pulse * 0.03)
	rig.position.y = -14.0 + sin(_time * 2.8) * 5.0
	var sh_sc: float = 1.45 - sin(_time * 2.8) * 0.08
	shadow_sprite.scale = Vector2(sh_sc, 1.15)

	if _repelled or GameManager.current_state != GameManager.GameState.PLAYING:
		return

	EventBus.objective_target_changed.emit(global_position, true)

	if phase >= 2:
		_strike_timer -= delta
		if _strike_timer <= 0.0:
			_strike_timer = 3.4
			_spawn_glacial_strikes()

	if _swoop_timer > 0.0:
		_swoop_timer -= delta
		var swoop_spd: float = 152.0 if phase >= 2 else 125.0
		global_position = global_position.move_toward(_swoop_target, swoop_spd * delta)
		if _swoop_timer <= 0.0:
			_fire_frost_fan()
		return

	var move_spd: float = STATS_RES.move_speed * (1.32 if phase >= 2 else 1.0)
	var hover_off: Vector2 = Vector2(sin(_time * 0.9) * 76.0, cos(_time * 1.1) * 16.0)
	var target_hover: Vector2 = anchor_pos + hover_off
	global_position = global_position.move_toward(target_hover, move_spd * delta)

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = 2.35 if phase >= 2 else 3.0
		var player: Node2D = _find_player()
		if player != null:
			_swoop_target = player.global_position + Vector2(0.0, -24.0)
			_swoop_timer = 0.80


func _enter_phase_two() -> void:
	phase = 2
	_strike_timer = 1.1
	AudioManager.duck_music_for_voice(-5.5, 0.7)
	EventBus.sfx_requested.emit(SFX_ROAR, 0.12)
	EventBus.camera_shake_requested.emit(5.5, 0.45)
	EventBus.hit_burst_requested.emit(global_position, Color(0.95, 0.35, 0.55, 1.0), 20)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_color", Color(0.95, 0.32, 0.52, 1.0))
		_flash_mat.set_shader_parameter(&"aura_amount", 0.72)
	EventBus.boss_phase_changed.emit(2, "KRAVOK-VEYR: FURIA GLACIAL!")


func _spawn_glacial_strikes() -> void:
	var player: Node2D = _find_player()
	if player == null or get_parent() == null:
		return
	var rand_off: Vector2 = Vector2(randf_range(-42.0, 42.0), randf_range(-28.0, 28.0))
	var offsets: Array[Vector2] = [Vector2.ZERO, rand_off]
	for off: Vector2 in offsets:
		var strike: GlacialStrike = STRIKE_SCENE.instantiate() as GlacialStrike
		if strike != null:
			strike.global_position = player.global_position + off
			get_parent().add_child(strike)


func _fire_frost_fan() -> void:
	var player: Node2D = _find_player()
	if player == null or get_parent() == null:
		return
	var origin: Vector2 = global_position + Vector2(0.0, -2.0)
	var base_dir: Vector2 = (player.global_position - origin).normalized()
	var angles: Array[float] = (
		[-36.0, -18.0, 0.0, 18.0, 36.0] if phase >= 2 else [-24.0, 0.0, 24.0]
	)
	for angle_deg: float in angles:
		var bolt: FrostBolt = BOLT_SCENE.instantiate() as FrostBolt
		if bolt != null:
			bolt.global_position = origin
			bolt.direction = base_dir.rotated(deg_to_rad(angle_deg))
			bolt.speed = 132.0 if phase >= 2 else 115.0
			get_parent().add_child(bolt)


func _find_player() -> Node2D:
	var players: Array[Node] = get_tree().get_nodes_in_group(&"player")
	if not players.is_empty() and players[0] is Node2D:
		return players[0] as Node2D
	return null


func _setup_flash_material() -> void:
	_flash_mat = ShaderMaterial.new()
	_flash_mat.resource_local_to_scene = true
	_flash_mat.shader = FLASH_SHADER
	body_sprite.material = _flash_mat


func _set_flash(val: float) -> void:
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", val)


func _on_health_changed(current: int, max_hp: int) -> void:
	EventBus.boss_health_changed.emit(current, max_hp)
	if phase == 1 and current > 0 and current * 2 <= max_hp:
		_enter_phase_two()


func _on_damaged(amount: int, _kb: Vector2) -> void:
	EventBus.sfx_requested.emit(SFX_HIT, 0.06)
	var is_big: bool = amount >= 28
	var col: Color = Color(1.0, 0.86, 0.32, 1.0) if is_big else Color(0.75, 0.96, 1.0, 1.0)
	EventBus.damage_number_requested.emit(
		global_position + Vector2(0.0, -24.0), str(amount), col, is_big
	)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", 1.0)
		if _flash_tween != null and _flash_tween.is_valid():
			_flash_tween.kill()
		_flash_tween = create_tween()
		_flash_tween.tween_method(_set_flash, 1.0, 0.0, 0.14)


func _on_died() -> void:
	_repelled = true
	hitbox.deactivate()
	GameManager.dragon_repelled = true
	AudioManager.duck_music_for_voice(-5.5, 0.8)
	EventBus.sfx_requested.emit(SFX_ROAR, -0.05)
	EventBus.camera_shake_requested.emit(6.5, 0.5)
	EventBus.hit_burst_requested.emit(global_position, Color(0.65, 0.95, 1.0, 1.0), 24)
	EventBus.score_changed.emit(GameManager.score + 150)
	GameManager.progression.add_xp(180, GameManager.story_flags)
	EventBus.boss_defeated.emit(STATS_RES.display_name)
	var tw: Tween = create_tween()
	tw.tween_property(self, "position:y", position.y - 160.0, 1.4)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 1.4)
	tw.tween_callback(queue_free)
