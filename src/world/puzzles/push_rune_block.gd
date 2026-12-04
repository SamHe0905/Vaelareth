class_name PushRuneBlock
extends CharacterBody2D

const BLOCK_TEX_PATH: String = "res://src/assets/sprites/puzzle_block_sprite.png"
const FALLBACK_TEX: Texture2D = preload("res://src/assets/sprites/crate_sprite.png")
const SFX_SLIDE: AudioStream = preload("res://src/assets/sfx/sfx_crate_break.wav")

const SLIDE_DIST: float = 28.0
const SLIDE_SPEED: float = 132.0

var is_locked: bool = false
var origin_pos: Vector2 = Vector2.ZERO

var _sliding: bool = false
var _slide_dir: Vector2 = Vector2.ZERO
var _slide_remaining: float = 0.0
var _player_near: Node2D = null
var _sprite: Sprite2D
var _prompt_lbl: Label


func _ready() -> void:
	origin_pos = position
	collision_layer = 1
	collision_mask = 1
	_build_nodes()


func _physics_process(delta: float) -> void:
	if is_locked or not _sliding:
		return
	var step_dist: float = minf(_slide_remaining, SLIDE_SPEED * delta)
	var hit: KinematicCollision2D = move_and_collide(_slide_dir * step_dist)
	_slide_remaining -= step_dist
	if hit != null or _slide_remaining <= 0.0:
		_sliding = false
		_slide_remaining = 0.0
		EventBus.footstep_dust_requested.emit(
			global_position + Vector2(0.0, 6.0), Color(0.75, 0.88, 1.0, 1.0), 1.1
		)


func _unhandled_input(event: InputEvent) -> void:
	if is_locked or _player_near == null or GameManager.current_state != GameManager.GameState.PLAYING:
		return
	if event.is_action_pressed(&"interact"):
		push_away_from(_player_near.global_position)
		get_viewport().set_input_as_handled()


func push_away_from(pusher_pos: Vector2) -> void:
	if is_locked or _sliding:
		return
	var diff: Vector2 = global_position - pusher_pos
	if absf(diff.x) >= absf(diff.y):
		_slide_dir = Vector2(1.0 if diff.x >= 0.0 else -1.0, 0.0)
	else:
		_slide_dir = Vector2(0.0, 1.0 if diff.y >= 0.0 else -1.0)
	_sliding = true
	_slide_remaining = SLIDE_DIST
	AudioManager.play_sfx_pitched(SFX_SLIDE, 0.72, 0.04)
	EventBus.footstep_dust_requested.emit(
		global_position + Vector2(0.0, 6.0), Color(0.80, 0.90, 1.0, 1.0), 1.0
	)


func lock_to_position(target_pos: Vector2) -> void:
	is_locked = true
	_sliding = false
	global_position = target_pos
	if _sprite != null:
		_sprite.modulate = Color(0.68, 1.0, 0.82, 1.0)
	if _prompt_lbl != null:
		_prompt_lbl.visible = false


func _build_nodes() -> void:
	var cs: CollisionShape2D = CollisionShape2D.new()
	var sh: RectangleShape2D = RectangleShape2D.new()
	sh.size = Vector2(22.0, 20.0)
	cs.shape = sh
	add_child(cs)

	_sprite = Sprite2D.new()
	if ResourceLoader.exists(BLOCK_TEX_PATH):
		_sprite.texture = load(BLOCK_TEX_PATH) as Texture2D
	else:
		_sprite.texture = FALLBACK_TEX
	_sprite.position = Vector2(0.0, -4.0)
	add_child(_sprite)

	var sensor: Area2D = Area2D.new()
	sensor.collision_layer = 128
	sensor.collision_mask = 2 | 8
	var scs: CollisionShape2D = CollisionShape2D.new()
	var ssh: CircleShape2D = CircleShape2D.new()
	ssh.radius = 24.0
	scs.shape = ssh
	sensor.add_child(scs)
	sensor.body_entered.connect(_on_sensor_body_entered)
	sensor.body_exited.connect(_on_sensor_body_exited)
	sensor.area_entered.connect(_on_sensor_area_entered)
	add_child(sensor)

	_prompt_lbl = Label.new()
	_prompt_lbl.text = "[E / J] Empurrar"
	_prompt_lbl.position = Vector2(-40.0, -34.0)
	_prompt_lbl.custom_minimum_size = Vector2(80.0, 12.0)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.visible = false
	UiStyleHelper.style_label(_prompt_lbl, 6, UiStyleHelper.COL_GOLD)
	_prompt_lbl.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_prompt_lbl.add_theme_constant_override(&"outline_size", 2)
	add_child(_prompt_lbl)


func _on_sensor_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"player") and not is_locked:
		_player_near = body
		_prompt_lbl.visible = true


func _on_sensor_body_exited(body: Node2D) -> void:
	if body == _player_near:
		_player_near = null
		_prompt_lbl.visible = false


func _on_sensor_area_entered(area: Area2D) -> void:
	if is_locked:
		return
	if (area.collision_layer & 8) != 0:
		var players: Array[Node] = get_tree().get_nodes_in_group(&"player")
		if not players.is_empty() and players[0] is Node2D:
			push_away_from((players[0] as Node2D).global_position)
