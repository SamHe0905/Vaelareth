class_name KravokVeyr
extends Node2D

enum BossState {
	HOVER,
	SWOOP_WINDUP,
	SWOOP_DIVE,
	BREATH_WINDUP,
	PUNISH_LANDED,
	STAGGERED,
}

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
const SFX_CHARGE: AudioStream = preload("res://src/assets/sfx/sfx_astral_cast.wav")
const SFX_STAGGER: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")

const MAX_POISE: float = 100.0
const STAGGER_DURATION: float = 2.8

var anchor_pos: Vector2 = Vector2.ZERO
var phase: int = 1
var boss_state: BossState = BossState.HOVER
var current_poise: float = 0.0
var stagger_timer: float = 0.0
var is_punishable: bool = false
var telegraph_overlay: EnemyTelegraphOverlay = null

var _time: float = 0.0
var _state_timer: float = 0.0
var _attack_timer: float = 1.9
var _strike_timer: float = 3.6
var _poise_idle_timer: float = 0.0
var _pattern_step: int = 0
var _swoop_target: Vector2 = Vector2.ZERO
var _aim_dir: Vector2 = Vector2.DOWN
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
	health_component.damage_modifier = _modify_taken_damage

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

	telegraph_overlay = EnemyTelegraphOverlay.new()
	add_child(telegraph_overlay)

	hitbox.collision_layer = 32
	hitbox.collision_mask = 0
	hitbox.one_shot_per_activation = false
	hitbox.damage = STATS_RES.attack_damage
	hitbox.knockback_force = STATS_RES.knockback_force
	hitbox.deactivate()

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
	EventBus.boss_poise_changed.emit(0.0, MAX_POISE, false)


func _physics_process(delta: float) -> void:
	_time += delta
	_update_visual_rig()

	if _repelled or GameManager.current_state != GameManager.GameState.PLAYING:
		return

	EventBus.objective_target_changed.emit(global_position, true)

	if boss_state == BossState.STAGGERED:
		_tick_staggered(delta)
		return

	if phase >= 2 and boss_state == BossState.HOVER:
		_strike_timer -= delta
		if _strike_timer <= 0.0:
			_strike_timer = 3.8
			_spawn_glacial_strikes()

	if boss_state == BossState.SWOOP_WINDUP:
		_tick_swoop_windup(delta)
	elif boss_state == BossState.SWOOP_DIVE:
		_tick_swoop_dive(delta)
	elif boss_state == BossState.BREATH_WINDUP:
		_tick_breath_windup(delta)
	elif boss_state == BossState.PUNISH_LANDED:
		_tick_punish_landed(delta)
	else:
		_tick_hover(delta)


func add_poise_damage(amount: float) -> void:
	if _repelled or health_component.is_dead or boss_state == BossState.STAGGERED:
		return
	_poise_idle_timer = 0.0
	current_poise = minf(MAX_POISE, current_poise + maxf(0.0, amount))
	if current_poise >= MAX_POISE:
		_enter_staggered()
	else:
		EventBus.boss_poise_changed.emit(current_poise, MAX_POISE, false)


func start_swoop_telegraph() -> void:
	boss_state = BossState.SWOOP_WINDUP
	_state_timer = 0.0
	is_punishable = false
	hitbox.deactivate()
	var pl: Node2D = _find_player()
	if pl != null:
		_swoop_target = pl.global_position + Vector2(0.0, -14.0)
		var diff: Vector2 = _swoop_target - global_position
		_aim_dir = diff.normalized() if diff.length_squared() > 1.0 else Vector2.DOWN
	else:
		_swoop_target = anchor_pos + Vector2(0.0, 72.0)
		_aim_dir = Vector2.DOWN
	AudioManager.play_sfx_pitched(SFX_ROAR, 1.32, 0.04)


func start_breath_telegraph() -> void:
	boss_state = BossState.BREATH_WINDUP
	_state_timer = 0.0
	is_punishable = false
	hitbox.deactivate()
	_update_aim_to_player()
	AudioManager.play_sfx_pitched(SFX_CHARGE, 1.15, 0.04)


func _tick_hover(delta: float) -> void:
	hitbox.deactivate()
	is_punishable = false
	_poise_idle_timer += delta
	if _poise_idle_timer >= 2.6 and current_poise > 0.0:
		current_poise = maxf(0.0, current_poise - 10.0 * delta)
		EventBus.boss_poise_changed.emit(current_poise, MAX_POISE, false)

	var move_spd: float = STATS_RES.move_speed * (1.26 if phase >= 2 else 1.0)
	var hover_off: Vector2 = Vector2(sin(_time * 0.9) * 76.0, cos(_time * 1.1) * 16.0)
	global_position = global_position.move_toward(anchor_pos + hover_off, move_spd * delta)

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_timer = 1.95 if phase >= 2 else 2.55
		_pattern_step = (_pattern_step + 1) % 2
		if _pattern_step == 1:
			start_swoop_telegraph()
		else:
			start_breath_telegraph()


func _tick_swoop_windup(delta: float) -> void:
	var windup_dur: float = 0.48 if phase >= 2 else 0.60
	_state_timer += delta
	var prog: float = clampf(_state_timer / windup_dur, 0.0, 1.0)
	if telegraph_overlay != null:
		telegraph_overlay.set_telegraph(
			_aim_dir, prog, false, 48.0, Color(1.0, 0.24, 0.30, 1.0)
		)
	if _state_timer >= windup_dur:
		if telegraph_overlay != null:
			telegraph_overlay.clear_telegraph()
		boss_state = BossState.SWOOP_DIVE
		_state_timer = 0.0
		hitbox.activate(STATS_RES.attack_damage, STATS_RES.knockback_force)


func _tick_swoop_dive(delta: float) -> void:
	var dive_dur: float = 0.56 if phase >= 2 else 0.62
	var swoop_spd: float = 220.0 if phase >= 2 else 185.0
	_state_timer += delta
	global_position = global_position.move_toward(_swoop_target, swoop_spd * delta)
	if _state_timer >= dive_dur or global_position.distance_to(_swoop_target) <= 8.0:
		hitbox.deactivate()
		_enter_punish_window()


func _tick_breath_windup(delta: float) -> void:
	var windup_dur: float = 0.44 if phase >= 2 else 0.54
	_state_timer += delta
	if _state_timer < windup_dur * 0.65:
		_update_aim_to_player()
	var prog: float = clampf(_state_timer / windup_dur, 0.0, 1.0)
	if telegraph_overlay != null:
		telegraph_overlay.set_telegraph(
			_aim_dir, prog, false, 44.0, Color(0.36, 0.92, 1.0, 1.0)
		)
	if _state_timer >= windup_dur:
		if telegraph_overlay != null:
			telegraph_overlay.clear_telegraph()
		_fire_frost_fan()
		_enter_punish_window()


func _enter_punish_window() -> void:
	boss_state = BossState.PUNISH_LANDED
	_state_timer = 0.0
	is_punishable = true
	hitbox.deactivate()
	EventBus.impact_ring_requested.emit(global_position, Color(1.0, 0.88, 0.36, 1.0), 1.35)
	EventBus.damage_number_requested.emit(
		global_position + Vector2(0.0, -40.0), "EXPOSTO!", Color(1.0, 0.88, 0.34, 1.0), false
	)


func _tick_punish_landed(delta: float) -> void:
	var punish_dur: float = 1.05 if phase >= 2 else 1.30
	_state_timer += delta
	if _state_timer >= punish_dur:
		is_punishable = false
		boss_state = BossState.HOVER
		_state_timer = 0.0


func _enter_staggered() -> void:
	boss_state = BossState.STAGGERED
	stagger_timer = STAGGER_DURATION
	is_punishable = true
	hitbox.deactivate()
	if telegraph_overlay != null:
		telegraph_overlay.clear_telegraph()
		telegraph_overlay.set_staggered(true)
	AudioManager.play_sfx_pitched(SFX_STAGGER, 0.92, 0.03)
	EventBus.camera_shake_requested.emit(5.2, 0.32)
	EventBus.hitstop_requested.emit(0.065)
	EventBus.impact_ring_requested.emit(global_position, Color(1.0, 0.90, 0.32, 1.0), 2.1)
	EventBus.damage_number_requested.emit(
		global_position + Vector2(0.0, -44.0),
		"POSTURA QUEBRADA!",
		Color(1.0, 0.90, 0.30, 1.0),
		true
	)
	EventBus.boss_staggered.emit(STATS_RES.display_name, STAGGER_DURATION)
	EventBus.boss_poise_changed.emit(MAX_POISE, MAX_POISE, true)


func _tick_staggered(delta: float) -> void:
	stagger_timer = maxf(0.0, stagger_timer - delta)
	EventBus.boss_poise_changed.emit(
		MAX_POISE * (stagger_timer / STAGGER_DURATION), MAX_POISE, true
	)
	if stagger_timer <= 0.0:
		current_poise = 0.0
		is_punishable = false
		boss_state = BossState.HOVER
		if telegraph_overlay != null:
			telegraph_overlay.set_staggered(false)
		EventBus.boss_poise_changed.emit(0.0, MAX_POISE, false)


func _update_visual_rig() -> void:
	if boss_state == BossState.STAGGERED:
		rig.position.y = lerpf(rig.position.y, -2.0, 0.25)
		body_sprite.scale = Vector2(1.06, 0.90)
		body_sprite.modulate = Color(1.0, 0.92, 0.48, 1.0)
		shadow_sprite.scale = Vector2(1.58, 1.22)
		return
	if boss_state == BossState.PUNISH_LANDED:
		rig.position.y = lerpf(rig.position.y, -4.0, 0.22)
		body_sprite.scale = Vector2(1.04, 0.94)
		body_sprite.modulate = Color(1.0, 0.95, 0.72, 1.0)
		shadow_sprite.scale = Vector2(1.52, 1.18)
		return
	body_sprite.modulate = Color.WHITE
	var wing_freq: float = 6.2 if phase >= 2 else 3.8
	var pulse: float = sin(_time * wing_freq)
	body_sprite.scale = Vector2(1.0 + pulse * 0.045, 1.0 - pulse * 0.03)
	var target_y: float = -22.0 if boss_state == BossState.SWOOP_WINDUP else -14.0
	rig.position.y = target_y + sin(_time * 2.8) * 5.0
	var sh_sc: float = 1.45 - sin(_time * 2.8) * 0.08
	shadow_sprite.scale = Vector2(sh_sc, 1.15)


func _enter_phase_two() -> void:
	phase = 2
	_strike_timer = 1.4
	health_component.trigger_invulnerability(0.75)
	AudioManager.duck_music_for_voice(-5.5, 0.7)
	EventBus.sfx_requested.emit(SFX_ROAR, 0.12)
	EventBus.camera_shake_requested.emit(5.5, 0.45)
	EventBus.hit_burst_requested.emit(global_position, Color(0.95, 0.35, 0.55, 1.0), 22)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_color", Color(0.95, 0.32, 0.52, 1.0))
		_flash_mat.set_shader_parameter(&"aura_amount", 0.72)
	EventBus.boss_phase_changed.emit(2, "KRAVOK-VEYR: FURIA GLACIAL!")


func _spawn_glacial_strikes() -> void:
	var player: Node2D = _find_player()
	if player == null or get_parent() == null:
		return
	var rand_off: Vector2 = Vector2(randf_range(-44.0, 44.0), randf_range(-28.0, 28.0))
	var offsets: Array[Vector2] = [Vector2.ZERO, rand_off]
	for off: Vector2 in offsets:
		var strike: GlacialStrike = STRIKE_SCENE.instantiate() as GlacialStrike
		if strike != null:
			strike.global_position = player.global_position + off
			get_parent().add_child(strike)


func _fire_frost_fan() -> void:
	var origin: Vector2 = global_position + Vector2(0.0, -2.0)
	if get_parent() == null:
		return
	var angles: Array[float] = (
		[-36.0, -18.0, 0.0, 18.0, 36.0] if phase >= 2 else [-24.0, 0.0, 24.0]
	)
	for angle_deg: float in angles:
		var bolt: FrostBolt = BOLT_SCENE.instantiate() as FrostBolt
		if bolt != null:
			bolt.global_position = origin
			bolt.direction = _aim_dir.rotated(deg_to_rad(angle_deg))
			bolt.speed = 132.0 if phase >= 2 else 114.0
			get_parent().add_child(bolt)
	AudioManager.play_sfx_pitched(SFX_CHARGE, 0.92, 0.05)


func _update_aim_to_player() -> void:
	var pl: Node2D = _find_player()
	if pl != null:
		var diff: Vector2 = pl.global_position - global_position
		if diff.length_squared() > 1.0:
			_aim_dir = diff.normalized()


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


func _modify_taken_damage(raw: int) -> int:
	var mult: float = 1.0
	if boss_state == BossState.STAGGERED:
		mult += 0.50
	elif is_punishable:
		mult += 0.30
	return maxi(1, int(roundf(float(raw) * mult)))


func _on_health_changed(current: int, max_hp: int) -> void:
	EventBus.boss_health_changed.emit(current, max_hp)
	if phase == 1 and current > 0 and current * 2 <= max_hp:
		_enter_phase_two()


func _on_damaged(amount: int, _kb: Vector2) -> void:
	EventBus.sfx_requested.emit(SFX_HIT, 0.06)
	var is_big: bool = amount >= 28 or boss_state == BossState.STAGGERED or is_punishable
	var col: Color = Color(1.0, 0.86, 0.32, 1.0) if is_big else Color(0.75, 0.96, 1.0, 1.0)
	EventBus.damage_number_requested.emit(
		global_position + Vector2(0.0, -24.0), str(amount), col, is_big
	)
	if boss_state != BossState.STAGGERED:
		add_poise_damage(clampf(float(amount) * 0.55, 8.0, 24.0))
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", 1.0)
		if _flash_tween != null and _flash_tween.is_valid():
			_flash_tween.kill()
		_flash_tween = create_tween()
		_flash_tween.tween_method(_set_flash, 1.0, 0.0, 0.14)


func _on_died() -> void:
	_repelled = true
	hitbox.deactivate()
	if telegraph_overlay != null:
		telegraph_overlay.clear_telegraph()
		telegraph_overlay.set_staggered(false)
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
