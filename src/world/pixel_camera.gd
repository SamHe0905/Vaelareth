class_name PixelCamera
extends Camera2D

@export var target_path: NodePath
@export var follow_speed: float = 9.5
@export var look_ahead_dist: float = 9.0

var _target: Node2D = null
var _smooth_pos: Vector2 = Vector2.ZERO
var _look_offset: Vector2 = Vector2.ZERO
var _shake_intensity: float = 0.0
var _shake_time: float = 0.0
var _shake_duration: float = 0.0
var _shake_phase: float = 0.0


func _init() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	zoom = Vector2.ONE
	position_smoothing_enabled = false
	if not target_path.is_empty():
		var node: Node = get_node_or_null(target_path)
		if node is Node2D:
			_target = node as Node2D
			_smooth_pos = _target.global_position
			global_position = _smooth_pos
	EventBus.camera_shake_requested.connect(_on_shake_requested)


func set_target(target_node: Node2D) -> void:
	_target = target_node
	if _target != null:
		_smooth_pos = _target.global_position
		_look_offset = Vector2.ZERO
		global_position = _smooth_pos


func set_world_bounds(width_px: int, height_px: int) -> void:
	limit_left = 0
	limit_top = 0
	limit_right = width_px
	limit_bottom = height_px


func _physics_process(delta: float) -> void:
	if _target != null and is_instance_valid(_target):
		var desired_look: Vector2 = Vector2.ZERO
		if _target is CharacterBody2D:
			var vel: Vector2 = (_target as CharacterBody2D).velocity
			if vel.length_squared() > 25.0:
				desired_look = vel.normalized() * look_ahead_dist
		var look_t: float = 1.0 - exp(-5.0 * delta)
		_look_offset = _look_offset.lerp(desired_look, look_t)

		var follow_t: float = 1.0 - exp(-follow_speed * delta)
		_smooth_pos = _smooth_pos.lerp(_target.global_position + _look_offset, follow_t)
		global_position = _smooth_pos

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		_shake_phase += delta * 58.0
		var decay: float = _shake_time / maxf(0.001, _shake_duration)
		var mag: float = _shake_intensity * decay * decay
		offset = Vector2(
			sin(_shake_phase) * mag + randf_range(-0.35, 0.35) * mag,
			cos(_shake_phase * 1.37) * mag + randf_range(-0.35, 0.35) * mag
		)
	else:
		offset = Vector2.ZERO


func _on_shake_requested(intensity: float, duration: float) -> void:
	if intensity >= _shake_intensity or _shake_time <= 0.0:
		_shake_intensity = minf(intensity, 7.0)
		_shake_duration = maxf(0.05, duration)
		_shake_time = _shake_duration
