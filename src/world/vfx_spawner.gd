class_name VfxSpawner
extends Node2D

const DUST_TEX: Texture2D = preload("res://src/assets/sprites/dust_puff.png")
const RING_TEX: Texture2D = preload("res://src/assets/sprites/impact_ring.png")

const DMG_POOL_SIZE: int = 16
const BURST_POOL_SIZE: int = 10
const DUST_POOL_SIZE: int = 18
const RING_POOL_SIZE: int = 8
const GHOST_POOL_SIZE: int = 10

var _dmg_pool: Array[Dictionary] = []
var _dmg_cursor: int = 0
var _burst_pool: Array[CPUParticles2D] = []
var _burst_cursor: int = 0
var _dust_pool: Array[Dictionary] = []
var _dust_cursor: int = 0
var _ring_pool: Array[Dictionary] = []
var _ring_cursor: int = 0
var _ghost_pool: Array[Dictionary] = []
var _ghost_cursor: int = 0
var _add_mat: CanvasItemMaterial = null


func _ready() -> void:
	z_index = 18
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_init_pools()
	EventBus.damage_number_requested.connect(_on_damage_number)
	EventBus.hit_burst_requested.connect(_on_hit_burst)
	EventBus.footstep_dust_requested.connect(_on_footstep_dust)
	EventBus.impact_ring_requested.connect(_on_impact_ring)
	EventBus.dash_ghost_requested.connect(_on_dash_ghost)


func _process(delta: float) -> void:
	_update_damage_pool(delta)
	_update_dust_pool(delta)
	_update_ring_pool(delta)
	_update_ghost_pool(delta)


func _init_pools() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for _i: int in range(DMG_POOL_SIZE):
		var lbl: Label = Label.new()
		lbl.visible = false
		UiStyleHelper.style_label(lbl, 8, Color.WHITE, true)
		lbl.add_theme_color_override(&"font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
		lbl.add_theme_constant_override(&"outline_size", 2)
		add_child(lbl)
		_dmg_pool.append({
			"node": lbl,
			"active": false,
			"t": 0.0,
			"dur": 0.55,
			"start_pos": Vector2.ZERO,
			"rise": 16.0,
			"big": false,
		})

	for _j: int in range(BURST_POOL_SIZE):
		var burst: CPUParticles2D = CPUParticles2D.new()
		burst.emitting = false
		burst.one_shot = true
		burst.explosiveness = 0.94
		burst.lifetime = 0.34
		burst.spread = 180.0
		burst.gravity = Vector2(0.0, 82.0)
		burst.initial_velocity_min = 34.0
		burst.initial_velocity_max = 98.0
		burst.damping_min = 40.0
		burst.damping_max = 80.0
		burst.scale_amount_min = 1.4
		burst.scale_amount_max = 3.2
		burst.material = _add_mat
		add_child(burst)
		_burst_pool.append(burst)

	for _k: int in range(DUST_POOL_SIZE):
		var sp: Sprite2D = Sprite2D.new()
		sp.texture = DUST_TEX
		sp.hframes = 4
		sp.visible = false
		sp.z_index = -16
		add_child(sp)
		_dust_pool.append({
			"node": sp,
			"active": false,
			"t": 0.0,
			"dur": 0.28,
			"vel": Vector2.ZERO,
			"base_scale": 1.0,
		})

	for _m: int in range(RING_POOL_SIZE):
		var rsp: Sprite2D = Sprite2D.new()
		rsp.texture = RING_TEX
		rsp.hframes = 4
		rsp.visible = false
		rsp.z_index = 3
		rsp.material = _add_mat
		add_child(rsp)
		_ring_pool.append({
			"node": rsp,
			"active": false,
			"t": 0.0,
			"dur": 0.20,
			"base_scale": 1.0,
		})

	for _g: int in range(GHOST_POOL_SIZE):
		var gsp: Sprite2D = Sprite2D.new()
		gsp.visible = false
		gsp.z_index = -17
		gsp.material = _add_mat
		add_child(gsp)
		_ghost_pool.append({
			"node": gsp,
			"active": false,
			"t": 0.0,
			"dur": 0.18,
			"start_alpha": 0.55,
		})


func _on_damage_number(world_pos: Vector2, text: String, color: Color, big: bool) -> void:
	if _dmg_pool.is_empty():
		return
	var slot: Dictionary = _dmg_pool[_dmg_cursor]
	_dmg_cursor = (_dmg_cursor + 1) % _dmg_pool.size()
	var lbl: Label = slot["node"] as Label
	lbl.text = text
	lbl.add_theme_font_size_override(&"font_size", 10 if big else 8)
	lbl.add_theme_color_override(&"font_color", color)
	var start: Vector2 = world_pos + Vector2(randf_range(-6.0, 6.0), -20.0)
	lbl.position = start
	lbl.scale = Vector2(1.42, 1.42) if big else Vector2(1.22, 1.22)
	lbl.modulate.a = 1.0
	lbl.visible = true
	slot["active"] = true
	slot["t"] = 0.0
	slot["dur"] = 0.58 if big else 0.48
	slot["start_pos"] = start
	slot["rise"] = 22.0 if big else 15.0
	slot["big"] = big


func _on_hit_burst(world_pos: Vector2, color: Color, amount: int) -> void:
	if _burst_pool.is_empty():
		return
	var burst: CPUParticles2D = _burst_pool[_burst_cursor]
	_burst_cursor = (_burst_cursor + 1) % _burst_pool.size()
	burst.position = world_pos
	burst.amount = clampi(amount, 4, 22)
	burst.color = color
	burst.restart()
	burst.emitting = true


func _on_footstep_dust(world_pos: Vector2, color: Color, scale_mult: float) -> void:
	if _dust_pool.is_empty():
		return
	var slot: Dictionary = _dust_pool[_dust_cursor]
	_dust_cursor = (_dust_cursor + 1) % _dust_pool.size()
	var sp: Sprite2D = slot["node"] as Sprite2D
	sp.position = world_pos + Vector2(randf_range(-2.5, 2.5), randf_range(-1.0, 1.5))
	sp.frame = 0
	sp.modulate = Color(color.r, color.g, color.b, 0.78)
	sp.scale = Vector2(scale_mult, scale_mult)
	sp.visible = true
	slot["active"] = true
	slot["t"] = 0.0
	slot["dur"] = 0.28
	slot["vel"] = Vector2(randf_range(-10.0, 10.0), randf_range(-14.0, -6.0))
	slot["base_scale"] = scale_mult


func _on_impact_ring(world_pos: Vector2, color: Color, scale_mult: float) -> void:
	if _ring_pool.is_empty():
		return
	var slot: Dictionary = _ring_pool[_ring_cursor]
	_ring_cursor = (_ring_cursor + 1) % _ring_pool.size()
	var sp: Sprite2D = slot["node"] as Sprite2D
	sp.position = world_pos
	sp.frame = 0
	sp.modulate = Color(color.r, color.g, color.b, 0.92)
	sp.scale = Vector2(scale_mult * 0.7, scale_mult * 0.7)
	sp.visible = true
	slot["active"] = true
	slot["t"] = 0.0
	slot["dur"] = 0.19
	slot["base_scale"] = scale_mult


func _on_dash_ghost(
	tex: Texture2D, region_rect: Rect2, world_pos: Vector2, flip_h: bool, tint: Color
) -> void:
	if _ghost_pool.is_empty() or tex == null:
		return
	var slot: Dictionary = _ghost_pool[_ghost_cursor]
	_ghost_cursor = (_ghost_cursor + 1) % _ghost_pool.size()
	var sp: Sprite2D = slot["node"] as Sprite2D
	sp.texture = tex
	sp.region_enabled = region_rect.size.x > 0.0
	if sp.region_enabled:
		sp.region_rect = region_rect
	sp.position = world_pos
	sp.flip_h = flip_h
	sp.modulate = Color(tint.r, tint.g, tint.b, 0.56)
	sp.visible = true
	slot["active"] = true
	slot["t"] = 0.0
	slot["dur"] = 0.19
	slot["start_alpha"] = 0.56


func _update_damage_pool(delta: float) -> void:
	for slot: Dictionary in _dmg_pool:
		if not bool(slot["active"]):
			continue
		var t: float = float(slot["t"]) + delta
		var dur: float = float(slot["dur"])
		var lbl: Label = slot["node"] as Label
		if t >= dur:
			slot["active"] = false
			lbl.visible = false
			continue
		slot["t"] = t
		var p: float = t / dur
		var ease_out: float = 1.0 - pow(1.0 - p, 2.2)
		var start: Vector2 = slot["start_pos"] as Vector2
		lbl.position.y = start.y - float(slot["rise"]) * ease_out
		var sc: float = lerpf(1.38 if bool(slot["big"]) else 1.20, 1.0, minf(1.0, p * 4.5))
		lbl.scale = Vector2(sc, sc)
		lbl.modulate.a = 1.0 if p < 0.45 else clampf(1.0 - (p - 0.45) / 0.55, 0.0, 1.0)


func _update_dust_pool(delta: float) -> void:
	for slot: Dictionary in _dust_pool:
		if not bool(slot["active"]):
			continue
		var t: float = float(slot["t"]) + delta
		var dur: float = float(slot["dur"])
		var sp: Sprite2D = slot["node"] as Sprite2D
		if t >= dur:
			slot["active"] = false
			sp.visible = false
			continue
		slot["t"] = t
		var p: float = t / dur
		var vel: Vector2 = slot["vel"] as Vector2
		sp.position += vel * (1.0 - p * 0.65) * delta
		sp.frame = mini(3, int(p * 4.0))
		var sc: float = float(slot["base_scale"]) * (0.85 + p * 0.55)
		sp.scale = Vector2(sc, sc)
		sp.modulate.a = clampf((1.0 - p) * 0.80, 0.0, 1.0)


func _update_ring_pool(delta: float) -> void:
	for slot: Dictionary in _ring_pool:
		if not bool(slot["active"]):
			continue
		var t: float = float(slot["t"]) + delta
		var dur: float = float(slot["dur"])
		var sp: Sprite2D = slot["node"] as Sprite2D
		if t >= dur:
			slot["active"] = false
			sp.visible = false
			continue
		slot["t"] = t
		var p: float = t / dur
		sp.frame = mini(3, int(p * 4.0))
		var sc: float = float(slot["base_scale"]) * (0.70 + p * 0.75)
		sp.scale = Vector2(sc, sc)
		sp.modulate.a = clampf((1.0 - p) * 0.92, 0.0, 1.0)


func _update_ghost_pool(delta: float) -> void:
	for slot: Dictionary in _ghost_pool:
		if not bool(slot["active"]):
			continue
		var t: float = float(slot["t"]) + delta
		var dur: float = float(slot["dur"])
		var sp: Sprite2D = slot["node"] as Sprite2D
		if t >= dur:
			slot["active"] = false
			sp.visible = false
			continue
		slot["t"] = t
		var p: float = t / dur
		sp.modulate.a = float(slot["start_alpha"]) * (1.0 - p)
