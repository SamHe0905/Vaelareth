class_name PixelCamera
extends Camera2D

@export var target_path: NodePath
@export var follow_speed: float = 8.0

var _target: Node2D = null
var _shake_intensity: float = 0.0
var _shake_time: float = 0.0
var _shake_duration: float = 0.0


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
			global_position = _target.global_position.round()
	EventBus.camera_shake_requested.connect(_on_shake_requested)


func set_target(target_node: Node2D) -> void:
	_target = target_node
	if _target != null:
		global_position = _target.global_position.round()


func set_world_bounds(width_px: int, height_px: int) -> void:
	limit_left = 0
	limit_top = 0
	limit_right = width_px
	limit_bottom = height_px


func _physics_process(delta: float) -> void:
	if _target != null and is_instance_valid(_target):
		var weight: float = clampf(follow_speed * delta, 0.0, 1.0)
		var next_pos: Vector2 = global_position.lerp(_target.global_position, weight)
		global_position = next_pos.round()

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var decay: float = _shake_time / maxf(0.001, _shake_duration)
		var mag: float = _shake_intensity * decay
		offset = Vector2(
			roundf(randf_range(-mag, mag)),
			roundf(randf_range(-mag, mag))
		)
	else:
		offset = Vector2.ZERO


func _on_shake_requested(intensity: float, duration: float) -> void:
	if intensity >= _shake_intensity or _shake_time <= 0.0:
		_shake_intensity = intensity
		_shake_duration = maxf(0.05, duration)
		_shake_time = _shake_duration
