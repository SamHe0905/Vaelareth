class_name Player
extends CharacterBody2D

const SHEET: Texture2D = preload("res://src/assets/sprites/kaelen_sheet.png")
const SLASH_TEX: Texture2D = preload("res://src/assets/sprites/slash_arc.png")
const FLASH_SHADER: Shader = preload("res://src/shaders/flash.gdshader")
const SFX_ATTACK_1: AudioStream = preload("res://src/assets/sfx/sfx_attack_1.wav")
const SFX_ATTACK_2: AudioStream = preload("res://src/assets/sfx/sfx_attack_2.wav")
const SFX_ATTACK_3: AudioStream = preload("res://src/assets/sfx/sfx_attack_3.wav")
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

var style_data: BattleStyleData
var facing_dir: Vector2 = Vector2.DOWN
var combo_step: int = 0
var combo_window_timer: float = 0.0
var dash_cooldown: float = 0.0
var force_energy: float = 40.0
var bm3_active: bool = false
var bm3_timer: float = 0.0
var pending_knockback: Vector2 = Vector2.ZERO
var anim_timer: float = 0.0

var _flash_mat: ShaderMaterial
var _flash_tween: Tween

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

	sprite.texture = SHEET
	sprite.hframes = 6
	sprite.vframes = 4
	sprite.frame_coords = Vector2i(0, 0)
	_setup_flash_material()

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
	health_component.died.connect(_on_died)

	state_machine.setup(self)
	EventBus.player_health_changed.emit(health_component.current_hp, health_component.max_hp)
	EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)


func _physics_process(delta: float) -> void:
	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
	if combo_window_timer > 0.0:
		combo_window_timer = maxf(0.0, combo_window_timer - delta)
		if combo_window_timer <= 0.0:
			combo_step = 0
	if bm3_active:
		bm3_timer = maxf(0.0, bm3_timer - delta)
		force_energy = (bm3_timer / BM3_DURATION) * MAX_ENERGY
		EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)
		EventBus.bm3_state_changed.emit(true, bm3_timer, BM3_DURATION)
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


func get_attack_damage(step: int) -> int:
	var base_dmg: float = float(style_data.stats.attack_damage if style_data != null else 18)
	if step == 2 and style_data != null:
		base_dmg *= style_data.combo_multiplier
	if bm3_active and style_data != null:
		base_dmg *= style_data.bm3_damage_bonus
	return int(roundf(base_dmg))


func add_energy(amount: float) -> void:
	if bm3_active:
		return
	force_energy = clampf(force_energy + amount, 0.0, MAX_ENERGY)
	EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)


func try_activate_bm3() -> void:
	if bm3_active or force_energy < MAX_ENERGY:
		return
	bm3_active = true
	bm3_timer = BM3_DURATION
	AudioManager.duck_music_for_voice(-5.5, 0.7)
	EventBus.sfx_requested.emit(SFX_BM3, 0.0)
	EventBus.camera_shake_requested.emit(4.0, 0.25)
	if _flash_mat != null:
		var aura_col: Color = (
			style_data.bm3_color if style_data != null else Color(1.0, 0.84, 0.28, 1.0)
		)
		_flash_mat.set_shader_parameter(&"aura_color", aura_col)
		_flash_mat.set_shader_parameter(&"aura_amount", 1.0)
	_trigger_flash(Color(1.0, 0.94, 0.55, 1.0), 0.28)
	EventBus.bm3_state_changed.emit(true, bm3_timer, BM3_DURATION)


func update_sprite_frame(col_idx: int) -> void:
	var row: int = _dir_to_row(facing_dir)
	sprite.frame_coords = Vector2i(col_idx, row)


func perform_slash_vfx(step: int) -> void:
	var offset_dist: float = style_data.attack_range * 0.72 if style_data != null else 16.0
	var dir_norm: Vector2 = facing_dir.normalized()
	hitbox.position = dir_norm * offset_dist
	slash_sprite.position = dir_norm * offset_dist + Vector2(0.0, -4.0)
	slash_sprite.rotation = dir_norm.angle()
	slash_sprite.frame = clampi(step, 0, 2)
	var accent: Color = (
		style_data.bm3_color if bm3_active else style_data.accent_color
	) if style_data != null else Color(0.29, 0.88, 0.96, 1.0)
	slash_sprite.modulate = accent
	slash_sprite.visible = true

	var sfx: AudioStream = SFX_ATTACK_1
	if step == 1:
		sfx = SFX_ATTACK_2
	elif step >= 2:
		sfx = SFX_ATTACK_3
	AudioManager.play_sfx_pitched(sfx, 1.0 + float(step) * 0.06, 0.03)


func hide_slash_vfx() -> void:
	slash_sprite.visible = false


func play_dash_sfx() -> void:
	EventBus.sfx_requested.emit(SFX_DASH, 0.06)


func _deactivate_bm3() -> void:
	bm3_active = false
	bm3_timer = 0.0
	if _flash_mat != null:
		_flash_mat.set_shader_parameter(&"aura_amount", 0.0)
	EventBus.bm3_state_changed.emit(false, 0.0, BM3_DURATION)
	EventBus.player_energy_changed.emit(force_energy, MAX_ENERGY)


func _resolve_style(style_id: String) -> BattleStyleData:
	if STYLE_MAP.has(style_id):
		return STYLE_MAP[style_id]
	return STYLE_MAP["espadachim_arcano"]


func _dir_to_row(d: Vector2) -> int:
	if absf(d.x) > absf(d.y):
		return 3 if d.x > 0.0 else 2
	return 0 if d.y >= 0.0 else 1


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


func _on_hitbox_confirmed(_target: Area2D) -> void:
	add_energy(18.0)
	EventBus.camera_shake_requested.emit(2.2, 0.10)


func _on_health_changed(current: int, max_hp: int) -> void:
	EventBus.player_health_changed.emit(current, max_hp)


func _on_damaged(_amount: int, knockback: Vector2) -> void:
	pending_knockback = knockback
	EventBus.sfx_requested.emit(SFX_HURT, 0.05)
	EventBus.camera_shake_requested.emit(3.5, 0.16)
	_trigger_flash(Color(1.0, 1.0, 1.0, 1.0), 0.18)
	if not health_component.is_dead:
		state_machine.transition_to(&"Hurt")


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
