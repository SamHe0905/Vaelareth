class_name RuneBarrierGate
extends StaticBody2D

const SFX_OPEN: AudioStream = preload("res://src/assets/sfx/sfx_word_wall.wav")

@export var gate_width: float = 112.0
@export var gate_color: Color = Color(0.32, 0.92, 1.0, 1.0)

var is_open: bool = false

var _beam_rect: ColorRect
var _core_line: ColorRect
var _left_post: ColorRect
var _right_post: ColorRect
var _status_label: Label
var _col_shape: CollisionShape2D
var _time: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build_visuals()


func _process(delta: float) -> void:
	if is_open:
		return
	_time += delta
	var pulse: float = 0.72 + 0.24 * sin(_time * 4.5)
	if _beam_rect != null:
		_beam_rect.modulate.a = pulse
	if _core_line != null:
		_core_line.modulate.a = 0.85 + 0.15 * sin(_time * 8.0)


func setup_gate(width_px: float, accent: Color, total_steps: int) -> void:
	gate_width = width_px
	gate_color = accent
	if _col_shape != null:
		var sh: RectangleShape2D = RectangleShape2D.new()
		sh.size = Vector2(gate_width, 16.0)
		_col_shape.shape = sh
	if _beam_rect != null:
		_beam_rect.position = Vector2(-gate_width * 0.5, -14.0)
		_beam_rect.size = Vector2(gate_width, 18.0)
		_beam_rect.color = Color(gate_color.r, gate_color.g, gate_color.b, 0.42)
	if _core_line != null:
		_core_line.position = Vector2(-gate_width * 0.5, -7.0)
		_core_line.size = Vector2(gate_width, 4.0)
		_core_line.color = gate_color.lightened(0.35)
	if _left_post != null:
		_left_post.position = Vector2(-gate_width * 0.5 - 6.0, -22.0)
	if _right_post != null:
		_right_post.position = Vector2(gate_width * 0.5, -22.0)
	set_progress(0, total_steps)


func set_progress(done: int, total: int) -> void:
	if _status_label != null and not is_open:
		_status_label.text = "SELO RUNICO %d/%d" % [done, total]


func open_gate(silent: bool = false) -> void:
	if is_open:
		return
	is_open = true
	if _col_shape != null:
		_col_shape.set_deferred(&"disabled", true)
	if _status_label != null:
		_status_label.visible = false
	if silent or DisplayServer.get_name() == "headless":
		visible = false
		return
	EventBus.sfx_requested.emit(SFX_OPEN, 0.04)
	EventBus.camera_shake_requested.emit(4.2, 0.30)
	EventBus.hit_burst_requested.emit(global_position, gate_color, 20)
	EventBus.impact_ring_requested.emit(global_position, gate_color, 1.8)
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.42)
	tw.tween_callback(_hide_self)


func _hide_self() -> void:
	visible = false


func _build_visuals() -> void:
	_col_shape = CollisionShape2D.new()
	var sh: RectangleShape2D = RectangleShape2D.new()
	sh.size = Vector2(gate_width, 16.0)
	_col_shape.shape = sh
	add_child(_col_shape)

	_beam_rect = ColorRect.new()
	_beam_rect.position = Vector2(-gate_width * 0.5, -14.0)
	_beam_rect.size = Vector2(gate_width, 18.0)
	_beam_rect.color = Color(gate_color.r, gate_color.g, gate_color.b, 0.42)
	_beam_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_beam_rect)

	_core_line = ColorRect.new()
	_core_line.position = Vector2(-gate_width * 0.5, -7.0)
	_core_line.size = Vector2(gate_width, 4.0)
	_core_line.color = gate_color.lightened(0.35)
	_core_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_core_line)

	_left_post = ColorRect.new()
	_left_post.position = Vector2(-gate_width * 0.5 - 6.0, -22.0)
	_left_post.size = Vector2(6.0, 26.0)
	_left_post.color = Color(0.18, 0.22, 0.34, 1.0)
	_left_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_left_post)

	_right_post = ColorRect.new()
	_right_post.position = Vector2(gate_width * 0.5, -22.0)
	_right_post.size = Vector2(6.0, 26.0)
	_right_post.color = Color(0.18, 0.22, 0.34, 1.0)
	_right_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_right_post)

	_status_label = Label.new()
	_status_label.position = Vector2(-64.0, -32.0)
	_status_label.custom_minimum_size = Vector2(128.0, 14.0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyleHelper.style_label(_status_label, 6, UiStyleHelper.COL_GOLD, true)
	_status_label.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	_status_label.add_theme_constant_override(&"outline_size", 2)
	add_child(_status_label)
