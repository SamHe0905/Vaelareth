class_name Player
extends CharacterBody2D

const SHEET_ESPADACHIM: Texture2D = preload(
	"res://src/assets/sprites/kaelen_espadachim_anim.png"
)
const SHEET_GUERREIRO: Texture2D = preload(
	"res://src/assets/sprites/kaelen_guerreiro_anim.png"
)
const SHEET_ARCANISTA: Texture2D = preload(
	"res://src/assets/sprites/kaelen_arcanista_anim.png"
)
const SHADOW_TEX: Texture2D = preload("res://src/assets/sprites/entity_shadow.png")
const SLASH_TEX: Texture2D = preload("res://src/assets/sprites/slash_arc.png")
const RUNE_TEX: Texture2D = preload("res://src/assets/sprites/bm3_rune.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const ASTRAL_BOLT_SCENE: PackedScene = preload("res://src/entities/player/astral_bolt.tscn")
const SFX_ATTACK_1: AudioStream = preload("res://src/assets/sfx/sfx_attack_1.wav")
const SFX_ATTACK_2: AudioStream = preload("res://src/assets/sfx/sfx_attack_2.wav")
const SFX_ATTACK_3: AudioStream = preload("res://src/assets/sfx/sfx_attack_3.wav")
const SFX_ASTRAL: AudioStream = preload("res://src/assets/sfx/sfx_astral_cast.wav")
const SFX_DASH: AudioStream = preload("res://src/assets/sfx/sfx_dash.wav")
const SFX_HURT: AudioStream = preload("res://src/assets/sfx/sfx_player_hurt.wav")
const SFX_BM3: AudioStream = preload("res://src/assets/sfx/sfx_bm3_activate.wav")

const STYLE_MAP: Dictionary[String, BattleStyleData] = {
	"espadachim_arcano": preload("res://src/data/style_espadachim.tres"),
	"guerreiro_midreth": preload("res://src/data/style_guerreiro.tres"),
	"arcanista_forca": preload("res://src/data/style_arcanista.tres"),
}

const MAX_ENERGY: float = 100.0
const BM3_DURATION: float = 12.0
const COMBO_DECAY: float = 2.6
const BASE_SPRITE_OFFSET_Y: float = -23.0
const WALK_STEP_FREQ: float = 10.5

var style_data: BattleStyleData
var facing_dir: Vector2 = Vector2.DOWN
var combo_step: int = 0
var combo_window_timer: float = 0.0
var combo_hits: int = 0
var combo_hits_timer: float = 0.0
var dash_cooldown: float = 0.0
var force_energy: float = 40.0
var bm3_active: bool = false
var bm3_timer: float = 0.0
var bm3_max_duration: float = BM3_DURATION
var pending_knockback: Vector2 = Vector2.ZERO
var anim_timer: float = 0.0

var _shadow_sprite: Sprite2D
var _flash_mat: ShaderMaterial
var _flash_tween: Tween
var _orbital_runes: Array[Sprite2D] = []
var _orbit_angle: float = 0.0
var _bm3_regen_accum: float = 0.0
var _visual_scale: Vector2 = Vector2.ONE
var _target_scale: Vector2 = Vector2.ONE
var _visual_rot: float = 0.0
var _target_rot: float = 0.0
var _default_faces_left: bool = false
var _last_walk_step: int = -1
var _iframes_blink_t: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var slash_sprite: Sprite2D = $SlashSprite
@onready var health_component: HealthComponent = $HealthComponent
@onready var hitbox: HitboxComponent = $HitboxComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var state_machine: StateMachine = $StateMachine


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	style_data = _resolve_style(GameManager.selected_style_id)
	if style_data != null and style_data.stats != null:
		health_component.apply_stats(style_data.stats, false)
	_apply_weapon_hp_bonus(false)
	EventBus.weapon_upgraded.connect(_on_weapon_upgraded)

	_build_ground_shadow()
	_default_faces_left = (GameManager.selected_style_id == "guerreiro_midreth")
	sprite.texture = _resolve_style_sheet(GameManager.selected_style_id)
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.position = Vector2.ZERO
	sprite.offset = Vector2(0.0, BASE_SPRITE_OFFSET_Y)
	sprite.flip_h = _default_faces_left
	_setup_flash_material()
	_build_bm3_runes()

	slash_sprite.texture = SLASH_TEX
	slash_sprite.hframes = 3
	slash_sprite.visible = false

	hitbox.collision_layer = 8
	hitbox.collision_mask = 0
	hitbox.deactivate()
	hitbox.hit_confirmed.connect(_on_hitbox_confirmed)

	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 32
	hurtbox.health_component = health_component

	health_component.health_changed.connect(_on_health_changed)
	health_component.damaged.connect(_on_damaged)
	health_component.healed.connect(_on_healed)
	health_component.died.connect(_on_died)

	state_machine.setup(self)
	EventBus.player_health_changed.emit(health_component.current_hp, health_component.max_hp)
	EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)


func _physics_process(delta: float) -> void:
	# Smooth frame-rate-independent spring squash & stretch + bottom-pivoted lean
	var spring_t: float = 1.0 - exp(-22.0 * delta)
	_visual_scale = _visual_scale.lerp(_target_scale, spring_t)
	_visual_rot = lerpf(_visual_rot, _target_rot, 1.0 - exp(-20.0 * delta))
	sprite.scale = _visual_scale
	sprite.rotation = _visual_rot

	# Smooth invulnerability visual shimmer (no harsh flickering)
	var is_invuln: bool = (
		health_component != null
		and health_component.is_invulnerable()
		and not health_component.is_dead
	)
	if is_invuln:
		_iframes_blink_t += delta * 26.0
		sprite.modulate.a = 0.68 + 0.32 * absf(sin(_iframes_blink_t))
	elif not health_component.is_dead:
		sprite.modulate.a = 1.0

	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if combo_window_timer > 0.0:
		combo_window_timer = maxf(0.0, combo_window_timer - delta)
		if combo_window_timer <= 0.0:
			combo_step = 0
	if combo_hits_timer > 0.0:
		combo_hits_timer = maxf(0.0, combo_hits_timer - delta)
		if combo_hits_timer <= 0.0:
			combo_hits = 0
			EventBus.combo_updated.emit(0, 0.0)
		else:
			EventBus.combo_updated.emit(combo_hits, combo_hits_timer / COMBO_DECAY)
	if bm3_active:
		var profile: Dictionary = GameManager.get_bm3_profile()
		var regen_rate: float = float(profile.get("regen", 0.0))
		if regen_rate > 0.0 and not health_component.is_dead:
			_bm3_regen_accum += regen_rate * delta
			if _bm3_regen_accum >= 1.0:
				var heal_pts: int = int(_bm3_regen_accum)
				_bm3_regen_accum -= float(heal_pts)
				health_component.heal(heal_pts)
		bm3_timer = maxf(0.0, bm3_timer - delta)
		force_energy = (bm3_timer / maxf(1.0, bm3_max_duration)) * MAX_ENERGY
		_update_bm3_runes(delta)
		EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)
		EventBus.bm3_state_changed.emit(true, bm3_timer, bm3_max_duration)
		if bm3_timer <= 0.0:
			_deactivate_bm3()


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"awaken_bm3"):
		try_activate_bm3()


func get_move_input() -> Vector2:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return Vector2.ZERO
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func get_move_speed() -> float:
	var base_spd: float = style_data.stats.move_speed if style_data != null else 96.0
	if bm3_active and style_data != null:
		return base_spd * style_data.bm3_speed_bonus
	return base_spd


func get_dash_speed() -> float:
	return style_data.dash_speed if style_data != null else 240.0


func get_attack_duration() -> float:
	if style_data != null and style_data.style_id == "espadachim_arcano":
		return 0.18
	if style_data != null and style_data.style_id == "guerreiro_midreth":
		return 0.24
	return 0.20


func get_attack_damage(step: int) -> int:
	var tier_info: Dictionary = CampaignRegistry.get_weapon_tier(GameManager.weapon_tier)
	var weapon_bonus: float = float(int(tier_info.get("dmg", 0)))
	var base_dmg: float = float(style_data.stats.attack_damage if style_data != null else 18)
	base_dmg += weapon_bonus
	if step == 2 and style_data != null:
		base_dmg *= style_data.combo_multiplier
	if bm3_active and style_data != null:
		var profile: Dictionary = GameManager.get_bm3_profile()
		base_dmg *= style_data.bm3_damage_bonus * float(profile.get("dmg_mult", 1.0))
	return int(roundf(base_dmg))


func add_energy(amount: float) -> void:
	if bm3_active:
		return
	force_energy = clampf(force_energy + amount, 0.0, MAX_ENERGY)
	EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)


func apply_squash(sx: float, sy: float) -> void:
	_visual_scale = Vector2(sx, sy)
	sprite.scale = _visual_scale


func emit_footstep_dust(scale_mult: float = 0.9) -> void:
	EventBus.footstep_dust_requested.emit(
		global_position + Vector2(0.0, 1.0), get_biome_dust_color(), scale_mult
	)


func get_biome_dust_color() -> Color:
	var rid: String = GameManager.current_region_id
	if rid == "geada_rubra" or rid == "trono_brumas":
		return Color(0.88, 0.96, 1.0, 1.0)
	if rid == "dunas_clamor":
		return Color(0.96, 0.80, 0.54, 1.0)
	if rid == "selva_lamento" or rid == "canion_nevoas":
		return Color(0.56, 0.94, 0.86, 1.0)
	if rid == "fenda_vestigio" or rid == "altar_eternidade":
		return Color(0.86, 0.52, 0.98, 1.0)
	return Color(0.76, 0.74, 0.78, 1.0)


func try_activate_bm3() -> void:
	if bm3_active or force_energy < MAX_ENERGY:
		return
	var profile: Dictionary = GameManager.get_bm3_profile()
	var aura_col: Color = profile.get("color", Color(1.0, 0.84, 0.28, 1.0)) as Color
	if GameManager.faction_id.is_empty() and style_data != null:
		aura_col = style_data.bm3_color
	bm3_active = true
	bm3_max_duration = float(profile.get("duration", BM3_DURATION))
	bm3_timer = bm3_max_duration
	_bm3_regen_accum = 0.0
	AudioManager.duck_music_for_voice(-5.5, 0.7)
	EventBus.sfx_requested.emit(SFX_BM3, 0.0)
	EventBus.camera_shake_requested.emit(4.5, 0.28)
	EventBus.hit_burst_requested.emit(
		global_position + Vector2(0.0, -12.0), aura_col, 18
	)
	EventBus.impact_ring_requested.emit(global_position + Vector2(0.0, -10.0), aura_col, 1.65)
	apply_squash(0.84, 1.20)
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_color", aura_col)
		_flash_mat.set_shader_parameter(&"aura_amount", 1.0)
	for rune: Sprite2D in _orbital_runes:
		rune.modulate = aura_col
		rune.visible = true
	_trigger_flash(aura_col.lightened(0.35), 0.28)
	EventBus.bm3_state_changed.emit(true, bm3_timer, bm3_max_duration)


func update_sprite_pose(mode: StringName, phase: float) -> void:
	if absf(facing_dir.x) > 0.15:
		var moving_left: bool = facing_dir.x < 0.0
		sprite.flip_h = (not moving_left) if _default_faces_left else moving_left
	var dir_sign: float = -1.0 if facing_dir.x < -0.1 else 1.0
	_target_scale = Vector2.ONE
	_target_rot = 0.0

	if mode == &"idle":
		_last_walk_step = -1
		var breath: float = sin(phase * 3.0) * 0.025
		_target_scale = Vector2(1.0 - breath * 0.45, 1.0 + breath)
		sprite.position = Vector2.ZERO
		_set_shadow_scale(1.0)
	elif mode == &"walk":
		var s: float = sin(phase * WALK_STEP_FREQ)
		var lift: float = absf(s)
		sprite.position = Vector2(0.0, -lift * 2.2)
		var forward_lean: float = clampf(facing_dir.x, -1.0, 1.0) * 0.065
		_target_rot = forward_lean + s * 0.055
		_set_shadow_scale(1.04 - lift * 0.14)
		var step_idx: int = int(floorf((phase * WALK_STEP_FREQ) / PI))
		if step_idx != _last_walk_step:
			_last_walk_step = step_idx
			apply_squash(1.07, 0.93)
			emit_footstep_dust(0.75)
	elif mode == &"attack_windup":
		sprite.position = Vector2.ZERO
		_target_rot = -dir_sign * 0.18
		_target_scale = Vector2(1.10, 0.90)
		_set_shadow_scale(1.06)
	elif mode == &"attack":
		sprite.position = Vector2(0.0, -1.0)
		_target_rot = dir_sign * 0.22
		_target_scale = Vector2(0.92, 1.10)
		_set_shadow_scale(1.08)
	elif mode == &"attack_follow":
		sprite.position = Vector2.ZERO
		_target_rot = dir_sign * 0.06
		_target_scale = Vector2.ONE
		_set_shadow_scale(1.02)
	elif mode == &"dash":
		sprite.position = Vector2(0.0, -2.0)
		_target_rot = dir_sign * 0.26
		_target_scale = Vector2(1.16, 0.86)
		_set_shadow_scale(0.88)
	elif mode == &"hurt":
		sprite.position = Vector2.ZERO
		_target_rot = -dir_sign * 0.22
		_target_scale = Vector2(1.14, 0.86)
		_set_shadow_scale(1.04)
	elif mode == &"dead":
		sprite.position = Vector2.ZERO
		_target_rot = -1.15 if sprite.flip_h else 1.15
		_target_scale = Vector2(1.06, 0.92)
		_set_shadow_scale(1.14)


func perform_slash_vfx(step: int) -> void:
	var offset_dist: float = style_data.attack_range * 0.78 if style_data != null else 18.0
	var dir_norm: Vector2 = facing_dir.normalized()
	hitbox.position = dir_norm * offset_dist + Vector2(0.0, -12.0)
	var scale_mult: float = 1.0
	if style_data != null and style_data.style_id == "guerreiro_midreth":
		scale_mult = 1.32
	elif bm3_active or step == 2:
		scale_mult = 1.24
	hitbox.scale = Vector2(scale_mult, scale_mult)

	slash_sprite.position = dir_norm * offset_dist + Vector2(0.0, -12.0)
	slash_sprite.rotation = dir_norm.angle()
	slash_sprite.z_index = -1 if dir_norm.y < -0.4 else 2
	slash_sprite.scale = Vector2(scale_mult * 0.75, scale_mult * 1.15)
	slash_sprite.frame = clampi(step, 0, 2)
	var tier_info: Dictionary = CampaignRegistry.get_weapon_tier(GameManager.weapon_tier)
	var weapon_col: Color = tier_info.get("color", Color(0.29, 0.88, 0.96, 1.0)) as Color
	var profile: Dictionary = GameManager.get_bm3_profile()
	var bm3_col: Color = (
		profile.get("color", Color(1.0, 0.84, 0.28, 1.0)) as Color
		if not GameManager.faction_id.is_empty()
		else (style_data.bm3_color if style_data != null else Color(1.0, 0.84, 0.28, 1.0))
	)
	var accent: Color = (
		bm3_col if bm3_active
		else (weapon_col if GameManager.weapon_tier > 0
			else (style_data.accent_color if style_data != null else weapon_col))
	)
	slash_sprite.modulate = accent
	slash_sprite.visible = true
	var tw: Tween = create_tween()
	tw.tween_property(
		slash_sprite, "scale", Vector2(scale_mult * 1.12, scale_mult * 0.95), 0.08
	)

	var sfx: AudioStream = SFX_ATTACK_1
	if step == 1:
		sfx = SFX_ATTACK_2
	elif step >= 2:
		sfx = SFX_ATTACK_3
	AudioManager.play_sfx_pitched(sfx, 1.0 + float(step) * 0.06, 0.03)

	var should_fire_bolt: bool = (
		(style_data != null and style_data.style_id == "arcanista_forca")
		or (bm3_active and step == 2)
	)
	if should_fire_bolt:
		_fire_astral_bolt(dir_norm, step, accent)


func hide_slash_vfx() -> void:
	slash_sprite.visible = false


func play_dash_sfx() -> void:
	EventBus.sfx_requested.emit(SFX_DASH, 0.06)


func spawn_dash_ghost() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tint: Color = (
		style_data.bm3_color if bm3_active else style_data.accent_color
	) if style_data != null else Color(0.35, 0.88, 1.0, 1.0)
	var ghost_pos: Vector2 = sprite.global_position + Vector2(0.0, BASE_SPRITE_OFFSET_Y)
	EventBus.dash_ghost_requested.emit(
		sprite.texture, Rect2(), ghost_pos, sprite.flip_h, tint
	)


func _build_ground_shadow() -> void:
	_shadow_sprite = Sprite2D.new()
	_shadow_sprite.name = "GroundShadow"
	_shadow_sprite.texture = SHADOW_TEX
	_shadow_sprite.position = Vector2(0.0, 1.0)
	_shadow_sprite.z_index = -1
	add_child(_shadow_sprite)


func _set_shadow_scale(s: float) -> void:
	if _shadow_sprite != null:
		_shadow_sprite.scale = Vector2(s, s)


func _fire_astral_bolt(dir_norm: Vector2, step: int, tint: Color) -> void:
	if get_parent() == null:
		return
	var bolt: AstralBolt = ASTRAL_BOLT_SCENE.instantiate() as AstralBolt
	if bolt == null:
		return
	bolt.global_position = global_position + dir_norm * 14.0 + Vector2(0.0, -12.0)
	bolt.direction = dir_norm
	bolt.bolt_damage = int(roundf(float(get_attack_damage(step)) * 0.85))
	bolt.bolt_color = tint
	get_parent().add_child(bolt)
	EventBus.sfx_requested.emit(SFX_ASTRAL, 0.06)


func _build_bm3_runes() -> void:
	for _i: int in range(3):
		var rune: Sprite2D = Sprite2D.new()
		rune.texture = RUNE_TEX
		rune.visible = false
		rune.z_index = 4
		add_child(rune)
		_orbital_runes.append(rune)


func _update_bm3_runes(delta: float) -> void:
	_orbit_angle += delta * 4.4
	for i: int in range(_orbital_runes.size()):
		var ang: float = _orbit_angle + float(i) * (TAU / 3.0)
		_orbital_runes[i].position = Vector2(cos(ang) * 18.0, -16.0 + sin(ang) * 9.0)


func _deactivate_bm3() -> void:
	bm3_active = false
	bm3_timer = 0.0
	_bm3_regen_accum = 0.0
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_amount", 0.0)
	for rune: Sprite2D in _orbital_runes:
		rune.visible = false
	EventBus.bm3_state_changed.emit(false, 0.0, bm3_max_duration)
	EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)


func _apply_weapon_hp_bonus(heal_diff: bool) -> void:
	if style_data == null or style_data.stats == null:
		return
	var tier_info: Dictionary = CampaignRegistry.get_weapon_tier(GameManager.weapon_tier)
	var hp_bonus: int = int(tier_info.get("hp", 0))
	var new_max: int = style_data.stats.max_hp + hp_bonus
	var diff: int = maxi(0, new_max - health_component.max_hp)
	health_component.max_hp = new_max
	if heal_diff and diff > 0:
		health_component.heal(diff)
	else:
		health_component.set_current_hp(mini(health_component.current_hp + diff, new_max))


func _on_weapon_upgraded(_tier_idx: int, _tier_name: String) -> void:
	_apply_weapon_hp_bonus(true)
	EventBus.hit_burst_requested.emit(
		global_position + Vector2(0.0, -14.0), Color(1.0, 0.84, 0.34, 1.0), 16
	)
	EventBus.impact_ring_requested.emit(
		global_position + Vector2(0.0, -12.0), Color(1.0, 0.86, 0.36, 1.0), 1.4
	)
	_trigger_flash(Color(1.0, 0.92, 0.45, 1.0), 0.24)


func _resolve_style(style_id: String) -> BattleStyleData:
	if STYLE_MAP.has(style_id):
		return STYLE_MAP[style_id]
	return STYLE_MAP["espadachim_arcano"]


func _resolve_style_sheet(style_id: String) -> Texture2D:
	if style_id == "guerreiro_midreth":
		return SHEET_GUERREIRO
	if style_id == "arcanista_forca":
		return SHEET_ARCANISTA
	return SHEET_ESPADACHIM


func _setup_flash_material() -> void:
	_flash_mat = ShaderMaterial.new()
	_flash_mat.resource_local_to_scene = true
	_flash_mat.shader = FLASH_SHADER
	sprite.material = _flash_mat


func _trigger_flash(col: Color, duration: float = 0.16) -> void:
	if _flash_mat == null:
		return
	_flash_mat.set_shader_parameter(&"flash_color", col)
	_flash_mat.set_shader_parameter(&"flash_amount", 1.0)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash_amount, 1.0, 0.0, duration)


func _set_flash_amount(val: float) -> void:
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"flash_amount", val)


func _on_hitbox_confirmed(target: Area2D) -> void:
	combo_hits += 1
	combo_hits_timer = COMBO_DECAY
	EventBus.combo_updated.emit(combo_hits, 1.0)
	var bonus_energy: float = 18.0 + minf(12.0, float(combo_hits) * 2.0)
	add_energy(bonus_energy)

	var is_heavy: bool = (
		combo_step == 2
		or bm3_active
		or (style_data != null and style_data.style_id == "guerreiro_midreth")
	)
	EventBus.hitstop_requested.emit(0.052 if is_heavy else 0.028)
	EventBus.camera_shake_requested.emit(3.2 if is_heavy else 1.8, 0.12)
	var spark_col: Color = (
		Color(1.0, 0.86, 0.32, 1.0) if (bm3_active or combo_step == 2) else Color(0.45, 0.94, 1.0)
	)
	EventBus.hit_burst_requested.emit(target.global_position, spark_col, 10 if is_heavy else 6)
	EventBus.impact_ring_requested.emit(
		target.global_position, spark_col, 1.25 if is_heavy else 0.85
	)


func _on_health_changed(current: int, max_hp: int) -> void:
	EventBus.player_health_changed.emit(current, max_hp)


func _on_healed(amount: int) -> void:
	EventBus.damage_number_requested.emit(
		global_position, "+%d" % amount, Color(0.42, 0.96, 0.62, 1.0), false
	)


func _on_damaged(amount: int, knockback: Vector2) -> void:
	pending_knockback = knockback
	combo_hits = 0
	combo_hits_timer = 0.0
	EventBus.combo_updated.emit(0, 0.0)
	EventBus.sfx_requested.emit(SFX_HURT, 0.05)
	EventBus.hitstop_requested.emit(0.042)
	EventBus.camera_shake_requested.emit(3.8, 0.18)
	EventBus.damage_number_requested.emit(
		global_position, "-%d" % amount, Color(0.98, 0.34, 0.40, 1.0), true
	)
	EventBus.impact_ring_requested.emit(
		global_position + Vector2(0.0, -12.0), Color(0.98, 0.34, 0.40, 1.0), 1.05
	)
	apply_squash(1.18, 0.82)
	_trigger_flash(Color(1.0, 0.88, 0.88, 1.0), 0.18)
	if not health_component.is_dead:
		state_machine.transition_to(&"Hurt")


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
