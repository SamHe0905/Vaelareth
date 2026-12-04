class_name CampaignBoss
extends Node2D

signal boss_finished(boss_id: String)

const TEX_SHADOW: Texture2D = preload("res://src/assets/sprites/kravok_shadow.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const BOLT_SCENE: PackedScene = preload("res://src/entities/enemies/kravok_veyr/frost_bolt.tscn")
const STRIKE_SCENE: PackedScene = preload(
	"res://src/entities/enemies/kravok_veyr/glacial_strike.tscn"
)
const SFX_HIT: AudioStream = preload("res://src/assets/sfx/sfx_hit.wav")
const SFX_ROAR: AudioStream = preload("res://src/assets/sfx/sfx_dragon_roar.wav")
const SFX_BLAST: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")

@export var boss_id: String = "boss"
@export var display_name: String = "Chefe"
@export var max_hp_value: int = 240
@export var attack_damage: int = 16
@export var move_speed: float = 72.0
@export var total_phases: int = 2
@export var phase2_title: String = "FASE 2 — FURIA"
@export var phase3_title: String = "FASE 3 — PALAVRA DA MORTALIDADE"
@export var boss_texture: Texture2D = null
@export var bolt_tint: Color = Color(0.98, 0.36, 0.52, 1.0)
@export var aura_color: Color = Color(0.95, 0.28, 0.48, 1.0)
@export var score_reward: int = 200
@export var is_flying: bool = false
@export var damage_reduction: float = 0.0

var anchor_pos: Vector2 = Vector2.ZERO
var phase: int = 1
var stagger_timer: float = 0.0
var max_poise: float = 100.0
var current_poise: float = 0.0

var _time: float = 0.0
var _attack_timer: float = 1.8
var _strike_timer: float = 3.0
var _special_timer: float = 4.6
var _dash_timer: float = 0.0
var _dash_target: Vector2 = Vector2.ZERO
var _lorian_eclipse_form: bool = false
var _flash_mat: ShaderMaterial
var _flash_tween: Tween
var _defeated: bool = false

@onready var shadow_sprite: Sprite2D = $Shadow
@onready var rig: Node2D = $Rig
@onready var body_sprite: Sprite2D = $Rig/Body
@onready var health_component: HealthComponent = $HealthComponent
@onready var hitbox: HitboxComponent = $Rig/HitboxComponent
@onready var hurtbox: HurtboxComponent = $Rig/HurtboxComponent


func _ready() -> void:
	anchor_pos = global_position
	z_index = 3 if is_flying else 0
	var ng_mult_hp: float = 1.0 + float(GameManager.ng_plus_cycle) * 0.35
	var ng_mult_atk: float = 1.0 + float(GameManager.ng_plus_cycle) * 0.20
	var st: EntityStats = EntityStats.new()
	st.display_name = display_name
	st.max_hp = int(roundf(float(max_hp_value) * ng_mult_hp))
	st.attack_damage = int(roundf(float(attack_damage) * ng_mult_atk))
	st.move_speed = move_speed
	st.knockback_force = 150.0
	st.invuln_duration = 0.14
	health_component.apply_stats(st, false)

	shadow_sprite.texture = TEX_SHADOW
	shadow_sprite.z_index = -1
	shadow_sprite.scale = Vector2(1.4, 1.1) if is_flying else Vector2(0.85, 0.65)
	shadow_sprite.position = Vector2(0.0, 24.0 if is_flying else 2.0)

	if boss_texture != null:
		body_sprite.texture = boss_texture
	body_sprite.position = Vector2(0.0, -14.0 if is_flying else -24.0)
	_setup_flash_material()
	_align_boss_shapes()

	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.one_shot_per_activation = false
	hitbox.damage = attack_damage
	hitbox.knockback_force = 150.0

	hurtbox.collision_layer = 64
	hurtbox.collision_mask = 8
	hurtbox.health_component = health_component

	health_component.health_changed.connect(_on_health_changed)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)

	AudioManager.duck_music_for_voice(-5.0, 0.7)
	EventBus.sfx_requested.emit(SFX_ROAR if is_flying else SFX_BLAST, 0.0)
	EventBus.camera_shake_requested.emit(4.8, 0.36)
	EventBus.boss_encounter_started.emit(display_name, health_component.max_hp)
	EventBus.boss_poise_changed.emit(0.0, max_poise, false)


func _physics_process(delta: float) -> void:
	_time += delta
	var freq: float = 5.4 if phase >= 2 else 3.4
	var pulse: float = sin(_time * freq)
	if is_flying:
		body_sprite.scale = Vector2(1.0 + pulse * 0.04, 1.0 - pulse * 0.03)
		rig.position.y = -14.0 + sin(_time * 2.8) * 5.0
	else:
		body_sprite.scale = Vector2(1.0, 1.0 + pulse * 0.03)
		rig.position.y = -6.0

	if _defeated or GameManager.current_state != GameManager.GameState.PLAYING:
		return

	if stagger_timer > 0.0:
		stagger_timer = maxf(0.0, stagger_timer - delta)
		body_sprite.modulate = Color(1.0, 0.90, 0.45, 1.0)
		EventBus.boss_poise_changed.emit(stagger_timer, 2.8, true)
		if stagger_timer <= 0.0:
			body_sprite.modulate = Color.WHITE
			current_poise = 0.0
			hitbox.activate(health_component.stats.attack_damage, 150.0)
			EventBus.boss_poise_changed.emit(0.0, max_poise, false)
		return
	if current_poise > 0.0:
		current_poise = maxf(0.0, current_poise - 3.5 * delta)
		EventBus.boss_poise_changed.emit(current_poise, max_poise, false)

	EventBus.objective_target_changed.emit(global_position, true)

	_special_timer -= delta
	if _special_timer <= 0.0:
		_special_timer = 3.8 if phase >= 2 else 5.2
		_trigger_unique_signature()

	if phase >= 2:
		_strike_timer -= delta
		if _strike_timer <= 0.0:
			_strike_timer = 2.4 if phase >= 3 else 3.2
			_spawn_ground_strikes()

	if _dash_timer > 0.0:
		_dash_timer -= delta
		var dash_spd: float = (move_speed * 2.15) if phase >= 2 else (move_speed * 1.75)
		global_position = global_position.move_toward(_dash_target, dash_spd * delta)
		if _dash_timer <= 0.0:
			_fire_projectile_fan()
		return

	var spd: float = move_speed * (1.25 if phase >= 2 else 1.0)
	var patrol: Vector2 = Vector2(sin(_time * 0.95) * 78.0, cos(_time * 1.15) * 20.0)
	global_position = global_position.move_toward(anchor_pos + patrol, spd * delta)

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = 1.85 if phase >= 3 else (2.25 if phase >= 2 else 2.85)
		var player: Node2D = _find_player()
		if player != null:
			_dash_target = player.global_position + Vector2(0.0, -22.0)
			_dash_timer = 0.72
			body_sprite.flip_h = (player.global_position.x < global_position.x)


func add_poise_damage(amount: float) -> void:
	if _defeated or stagger_timer > 0.0:
		return
	current_poise = minf(max_poise, current_poise + amount)
	EventBus.boss_poise_changed.emit(current_poise, max_poise, false)
	if current_poise >= max_poise:
		current_poise = 0.0
		apply_stagger(2.8)


func apply_stagger(duration: float = 2.6) -> void:
	if _defeated:
		return
	stagger_timer = maxf(stagger_timer, duration)
	_dash_timer = 0.0
	hitbox.deactivate()
	EventBus.damage_number_requested.emit(
		global_position + Vector2(0.0, -34.0), "STAGGER!", Color(1.0, 0.88, 0.30, 1.0), true
	)
	EventBus.impact_ring_requested.emit(global_position, Color(1.0, 0.88, 0.30, 1.0), 1.7)
	EventBus.boss_staggered.emit(display_name, duration)
	EventBus.boss_poise_changed.emit(stagger_timer, duration, true)


func _trigger_unique_signature() -> void:
	var player: Node2D = _find_player()
	if player == null or get_parent() == null:
		return
	if boss_id.contains("golem") or boss_id.contains("automaton"):
		_fire_radial_ring(8 if phase >= 2 else 6, 118.0)
		EventBus.camera_shake_requested.emit(4.5, 0.28)
		EventBus.impact_ring_requested.emit(global_position, aura_color, 1.9)
	elif boss_id.contains("vaelor"):
		var side: float = -76.0 if player.global_position.x > 384.0 else 76.0
		var blink_pos: Vector2 = Vector2(
			clampf(player.global_position.x + side, 110.0, 658.0),
			clampf(player.global_position.y - 12.0, 96.0, 420.0)
		)
		EventBus.hit_burst_requested.emit(global_position, aura_color, 12)
		global_position = blink_pos
		EventBus.impact_ring_requested.emit(global_position, aura_color, 1.35)
		_fire_projectile_fan()
	elif boss_id.contains("lorian"):
		_lorian_eclipse_form = not _lorian_eclipse_form
		bolt_tint = (
			Color(0.84, 0.34, 1.0, 1.0) if _lorian_eclipse_form else Color(1.0, 0.86, 0.36, 1.0)
		)
		if _flash_mat != null:
			_flash_mat.set_shader_parameter(&"aura_color", bolt_tint)
			_flash_mat.set_shader_parameter(&"aura_amount", 0.72)
		_fire_radial_ring(10 if _lorian_eclipse_form else 6, 128.0)
	elif boss_id.contains("valkharon"):
		_fire_radial_ring(10 if phase >= 2 else 8, 134.0)
		_spawn_ground_strikes()


func _fire_radial_ring(count: int, spd: float) -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -6.0)
	for i: int in range(count):
		var ang: float = (TAU / float(maxi(1, count))) * float(i) + _time * 0.4
		var bolt: FrostBolt = BOLT_SCENE.instantiate() as FrostBolt
		if bolt != null:
			bolt.global_position = origin
			bolt.direction = Vector2(cos(ang), sin(ang))
			bolt.speed = spd
			bolt.modulate = bolt_tint
			get_parent().add_child(bolt)


func _enter_phase(next_phase: int) -> void:
	phase = next_phase
	_strike_timer = 0.9
	AudioManager.duck_music_for_voice(-5.5, 0.7)
	EventBus.sfx_requested.emit(SFX_ROAR if is_flying else SFX_BLAST, 0.08)
	EventBus.camera_shake_requested.emit(5.5, 0.42)
	EventBus.hit_burst_requested.emit(global_position, aura_color, 22)
	EventBus.impact_ring_requested.emit(global_position, aura_color, 1.9)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_color", aura_color)
		_flash_mat.set_shader_parameter(&"aura_amount", 0.78 if phase == 2 else 1.0)
	var title: String = phase3_title if phase >= 3 else phase2_title
	EventBus.boss_phase_changed.emit(phase, title)


func _spawn_ground_strikes() -> void:
	var player: Node2D = _find_player()
	if player == null or get_parent() == null:
		return
	var count: int = 3 if phase >= 3 else 2
	for i: int in range(count):
		var off: Vector2 = (
			Vector2.ZERO if i == 0
			else Vector2(randf_range(-48.0, 48.0), randf_range(-34.0, 34.0))
		)
		var strike: GlacialStrike = STRIKE_SCENE.instantiate() as GlacialStrike
		if strike != null:
			strike.global_position = player.global_position + off
			strike.modulate = bolt_tint
			get_parent().add_child(strike)


func _fire_projectile_fan() -> void:
	var player: Node2D = _find_player()
	if player == null or get_parent() == null:
		return
	var origin: Vector2 = global_position + Vector2(0.0, -6.0)
	var base_dir: Vector2 = (player.global_position - origin).normalized()
	var angles: Array[float] = [-22.0, 0.0, 22.0]
	if phase == 2:
		angles = [-36.0, -18.0, 0.0, 18.0, 36.0]
	elif phase >= 3:
		angles = [-52.0, -30.0, -12.0, 12.0, 30.0, 52.0]
	for ang_deg: float in angles:
		var bolt: FrostBolt = BOLT_SCENE.instantiate() as FrostBolt
		if bolt != null:
			bolt.global_position = origin
			bolt.direction = base_dir.rotated(deg_to_rad(ang_deg))
			bolt.speed = 138.0 if phase >= 2 else 118.0
			bolt.modulate = bolt_tint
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


func _align_boss_shapes() -> void:
	var rad: float = 32.0 if is_flying else 20.0
	if boss_texture != null and boss_texture.get_width() >= 110:
		rad = 34.0
	for area: Area2D in [hitbox, hurtbox]:
		var cs: CollisionShape2D = area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs != null and cs.shape is CircleShape2D:
			var dup: CircleShape2D = (cs.shape as CircleShape2D).duplicate() as CircleShape2D
			dup.radius = rad
			cs.shape = dup
			cs.position = Vector2(0.0, -14.0 if is_flying else -20.0)


func _set_flash(val: float) -> void:
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", val)


func _on_health_changed(current: int, max_hp: int) -> void:
	EventBus.boss_health_changed.emit(current, max_hp)
	if current <= 0:
		return
	var ratio: float = float(current) / float(maxi(1, max_hp))
	if total_phases >= 3:
		if phase == 1 and ratio <= 0.66:
			_enter_phase(2)
		elif phase == 2 and ratio <= 0.33:
			_enter_phase(3)
	elif total_phases >= 2 and phase == 1 and ratio <= 0.50:
		_enter_phase(2)


func _on_damaged(amount: int, _kb: Vector2) -> void:
	if stagger_timer > 0.0 and not health_component.is_dead:
		var bonus_dmg: int = maxi(1, int(roundf(float(amount) * 0.50)))
		health_component.set_current_hp(maxi(1, health_component.current_hp - bonus_dmg))
	elif damage_reduction > 0.0 and not health_component.is_dead:
		var refund: int = int(roundf(float(amount) * clampf(damage_reduction, 0.0, 0.45)))
		if refund > 0:
			health_component.set_current_hp(
				mini(health_component.max_hp, health_component.current_hp + refund)
			)
	EventBus.sfx_requested.emit(SFX_HIT, 0.06)
	var is_big: bool = amount >= 28
	var col: Color = Color(1.0, 0.86, 0.32, 1.0) if is_big else Color(0.98, 0.84, 0.90, 1.0)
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
	_defeated = true
	hitbox.deactivate()
	AudioManager.duck_music_for_voice(-5.5, 0.8)
	EventBus.sfx_requested.emit(SFX_ROAR if is_flying else SFX_BLAST, -0.05)
	EventBus.camera_shake_requested.emit(6.5, 0.5)
	EventBus.hit_burst_requested.emit(global_position, aura_color, 28)
	EventBus.score_changed.emit(GameManager.score + score_reward)
	GameManager.progression.add_xp(maxi(140, score_reward), GameManager.story_flags)
	EventBus.boss_defeated.emit(display_name)
	boss_finished.emit(boss_id)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.9)
	tw.tween_callback(queue_free)
