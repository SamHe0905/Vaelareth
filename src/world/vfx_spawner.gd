class_name VfxSpawner
extends Node2D


func _ready() -> void:
	z_index = 18
	EventBus.damage_number_requested.connect(_on_damage_number)
	EventBus.hit_burst_requested.connect(_on_hit_burst)


func _on_damage_number(world_pos: Vector2, text: String, color: Color, big: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.position = world_pos + Vector2(randf_range(-6.0, 6.0), -18.0)
	lbl.add_theme_font_size_override(&"font_size", 11 if big else 8)
	lbl.add_theme_color_override(&"font_color", color)
	lbl.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	lbl.add_theme_constant_override(&"outline_size", 2)
	lbl.focus_mode = Control.FOCUS_NONE
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)

	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - (20.0 if big else 14.0), 0.55)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)


func _on_hit_burst(world_pos: Vector2, color: Color, amount: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var burst: CPUParticles2D = CPUParticles2D.new()
	burst.position = world_pos
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.amount = clampi(amount, 4, 24)
	burst.lifetime = 0.32
	burst.spread = 180.0
	burst.gravity = Vector2(0.0, 90.0)
	burst.initial_velocity_min = 28.0
	burst.initial_velocity_max = 76.0
	burst.scale_amount_min = 1.5
	burst.scale_amount_max = 3.0
	burst.color = color
	add_child(burst)
	burst.emitting = true
	var tw: Tween = create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(burst.queue_free)
