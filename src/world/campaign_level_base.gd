class_name CampaignLevelBase
extends Node2D

const HALO_TEX: Texture2D = preload("res://src/assets/sprites/glow_halo.png")
const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const WRAITH_SCENE: PackedScene = preload(
	"res://src/entities/enemies/frost_wraith/frost_wraith.tscn"
)
const CHECKPOINT_SCENE: PackedScene = preload("res://src/world/checkpoint_crystal.tscn")
const WARP_SCENE: PackedScene = preload("res://src/world/warp_portal.tscn")
const FORGE_SCENE: PackedScene = preload("res://src/world/forge_anvil.tscn")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")
const CRATE_SCENE: PackedScene = preload("res://src/world/destructible_crate.tscn")
const ELIXIR_SCENE: PackedScene = preload("res://src/world/healing_elixir_pickup.tscn")
const STORY_NPC_SCENE: PackedScene = preload("res://src/entities/npcs/story_npc.tscn")
const LORE_SCENE: PackedScene = preload("res://src/world/lore_tablet.tscn")
const DOOR_SCENE: PackedScene = preload("res://src/world/puzzles/zone_doorway.tscn")
const GATE_SCENE: PackedScene = preload("res://src/world/puzzles/rune_barrier_gate.tscn")
const PILLAR_SCENE: PackedScene = preload("res://src/world/puzzles/rune_order_pillar.tscn")
const RELAY_SCENE: PackedScene = preload("res://src/world/puzzles/timed_relay_crystal.tscn")
const PLATE_SCENE: PackedScene = preload("res://src/world/puzzles/floor_pressure_plate.tscn")
const BLOCK_SCENE: PackedScene = preload("res://src/world/puzzles/push_rune_block.tscn")
const HUD_SCENE: PackedScene = preload("res://src/ui/hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://src/ui/pause_menu.tscn")
const WORLD_MAP_SCENE: PackedScene = preload("res://src/ui/world_map_overlay.tscn")
const JOURNAL_SCENE: PackedScene = preload("res://src/ui/journal_overlay.tscn")

const WORLD_W: int = 768
const WORLD_H: int = 512

var _player: Player
var _camera: PixelCamera
var _ysort: Node2D
var _halos: Array[Sprite2D] = []
var _halo_time: float = 0.0
var _canvas_tint: CanvasModulate
var _npcs: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var reg_id: String = _get_region_id()
	GameManager.current_region_id = reg_id
	if reg_id != "boss_rush":
		GameManager.unlock_region(reg_id)
	var reg_name: String = (
		"Arena Boss Rush"
		if reg_id == "boss_rush"
		else str(CampaignRegistry.get_region(reg_id).get("name", reg_id))
	)

	if not _build_custom_world():
		_build_painted_world(_get_map_texture())
		_build_world_collisions(_get_collision_rects())

	_ysort = Node2D.new()
	_ysort.name = "YSortRoot"
	_ysort.y_sort_enabled = true
	add_child(_ysort)

	var vfx: VfxSpawner = VfxSpawner.new()
	vfx.name = "VfxSpawner"
	add_child(vfx)

	_canvas_tint = CanvasModulate.new()
	_canvas_tint.color = _get_ambient_tint()
	add_child(_canvas_tint)

	_spawn_core_actors()
	_spawn_region_content()
	_spawn_ambient_particles()

	var hud: CanvasLayer = HUD_SCENE.instantiate() as CanvasLayer
	add_child(hud)

	var pause_menu: CanvasLayer = PAUSE_SCENE.instantiate() as CanvasLayer
	add_child(pause_menu)
	if pause_menu.has_signal(&"manual_save_requested"):
		pause_menu.connect(&"manual_save_requested", _save_current_progress)

	var world_map: CanvasLayer = WORLD_MAP_SCENE.instantiate() as CanvasLayer
	add_child(world_map)

	var journal: CanvasLayer = JOURNAL_SCENE.instantiate() as CanvasLayer
	add_child(journal)

	_apply_pending_save()
	EventBus.region_changed.emit(reg_id, reg_name)
	EventBus.score_changed.emit(GameManager.score)
	var bgm: AudioStream = _get_bgm_stream()
	if bgm != null:
		EventBus.music_requested.emit(bgm, 0.8)
	EventBus.ambience_requested.emit(_get_ambience_stream(), 1.0)
	_on_region_ready()


func _process(delta: float) -> void:
	_halo_time += delta
	for i: int in range(_halos.size()):
		var h: Sprite2D = _halos[i]
		if is_instance_valid(h):
			var pulse: float = 0.88 + 0.14 * sin(_halo_time * 3.0 + float(i) * 1.1)
			h.scale = Vector2(pulse, pulse)


func _get_region_id() -> String:
	return "geada_rubra"


func _get_world_size() -> Vector2i:
	return Vector2i(WORLD_W, WORLD_H)


func get_world_bounds_size() -> Vector2:
	var ws: Vector2i = _get_world_size()
	return Vector2(float(ws.x), float(ws.y))


func _build_custom_world() -> bool:
	return false


func _get_map_texture() -> Texture2D:
	return null


func _get_bgm_stream() -> AudioStream:
	return null


func _get_ambience_stream() -> AudioStream:
	return null


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 444.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(320.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(448.0, 434.0)


func _get_forge_pos() -> Vector2:
	return Vector2.ZERO


func _get_ambient_tint() -> Color:
	return Color(1.0, 1.0, 1.0, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 46.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 22.0, 512.0),
		Rect2(746.0, 0.0, 22.0, 512.0),
	]


func _spawn_region_content() -> void:
	pass


func _spawn_ambient_particles() -> void:
	pass


func _on_region_ready() -> void:
	pass


func _spawn_core_actors() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	_player.add_to_group(&"player")
	_player.position = _get_spawn_pos()
	_ysort.add_child(_player)

	var ws: Vector2i = _get_world_size()
	_camera = PixelCamera.new()
	_camera.name = "PixelCamera"
	add_child(_camera)
	_camera.set_world_bounds(ws.x, ws.y)
	_camera.set_target(_player)
	_camera.make_current()

	var cp_pos: Vector2 = _get_checkpoint_pos()
	if cp_pos != Vector2.ZERO:
		var cp: CheckpointCrystal = CHECKPOINT_SCENE.instantiate() as CheckpointCrystal
		cp.position = cp_pos
		cp.save_triggered.connect(_save_current_progress)
		_ysort.add_child(cp)

	var wp_pos: Vector2 = _get_warp_pos()
	if wp_pos != Vector2.ZERO:
		var wp: WarpPortal = WARP_SCENE.instantiate() as WarpPortal
		wp.position = wp_pos
		_ysort.add_child(wp)

	var fg_pos: Vector2 = _get_forge_pos()
	if fg_pos != Vector2.ZERO:
		var fg: ForgeAnvil = FORGE_SCENE.instantiate() as ForgeAnvil
		fg.position = fg_pos
		_ysort.add_child(fg)


func _spawn_story_npc(
	npc_id: String,
	pos: Vector2,
	tex: Texture2D,
	prompt: String,
	callback: Callable,
	flip_h: bool = false
) -> StoryNpc:
	var npc: StoryNpc = STORY_NPC_SCENE.instantiate() as StoryNpc
	npc.npc_id = npc_id
	npc.position = pos
	npc.sprite_texture = tex
	npc.prompt_text = prompt
	npc.flip_horizontal = flip_h
	npc.interacted.connect(callback)
	_ysort.add_child(npc)
	_npcs[npc_id] = npc
	return npc


func _spawn_enemy(
	pos: Vector2,
	tex: Texture2D,
	hp: int,
	dmg: int,
	spd: float,
	tint: Color = Color.WHITE
) -> FrostWraith:
	var e: FrostWraith = WRAITH_SCENE.instantiate() as FrostWraith
	e.position = pos
	e.configure_variant(tex, hp, dmg, spd, tint)
	_ysort.add_child(e)
	return e


func _spawn_archetype_enemy(
	pos: Vector2,
	tex: Texture2D,
	hp: int,
	dmg: int,
	spd: float,
	arch: FrostWraith.Archetype,
	hunt_id: String = "",
	tint: Color = Color.WHITE
) -> FrostWraith:
	var e: FrostWraith = WRAITH_SCENE.instantiate() as FrostWraith
	e.position = pos
	e.configure_variant(tex, hp, dmg, spd, tint)
	var xp_v: int = maxi(35, int(roundf(float(hp) * 0.8)))
	var sc_v: int = 45 if arch == FrostWraith.Archetype.ELITE_CAPTAIN else 28
	e.configure_archetype(arch, xp_v, sc_v, hunt_id)
	_ysort.add_child(e)
	return e


func _spawn_lore_tablet(codex_id: String, pos: Vector2) -> LoreTablet:
	var tab: LoreTablet = LORE_SCENE.instantiate() as LoreTablet
	tab.codex_id = codex_id
	tab.position = pos
	_ysort.add_child(tab)
	return tab


func _spawn_zone_doorway(
	target_region: String,
	pos: Vector2,
	prompt: String,
	accent: Color = Color(0.45, 0.94, 1.0, 1.0),
	req_flag: String = ""
) -> ZoneDoorway:
	var door: ZoneDoorway = DOOR_SCENE.instantiate() as ZoneDoorway
	door.target_region_id = target_region
	door.prompt_text = prompt
	door.accent_color = accent
	door.required_flag = req_flag
	door.position = pos
	_ysort.add_child(door)
	return door


func _spawn_barrier_gate(
	pos: Vector2, width_px: float, accent: Color, total_steps: int
) -> RuneBarrierGate:
	var gate: RuneBarrierGate = GATE_SCENE.instantiate() as RuneBarrierGate
	gate.position = pos
	_ysort.add_child(gate)
	gate.setup_gate(width_px, accent, total_steps)
	return gate


func _spawn_order_pillar(
	pos: Vector2, step_idx: int, glyph: String, col: Color
) -> RuneOrderPillar:
	var p: RuneOrderPillar = PILLAR_SCENE.instantiate() as RuneOrderPillar
	p.step_index = step_idx
	p.glyph_label = glyph
	p.pillar_color = col
	p.position = pos
	_ysort.add_child(p)
	return p


func _spawn_timed_relay(
	pos: Vector2, rid: int, duration: float, col: Color
) -> TimedRelayCrystal:
	var r: TimedRelayCrystal = RELAY_SCENE.instantiate() as TimedRelayCrystal
	r.relay_id = rid
	r.charge_duration = duration
	r.active_color = col
	r.position = pos
	_ysort.add_child(r)
	return r


func _spawn_pressure_plate(pos: Vector2, pid: int) -> FloorPressurePlate:
	var pl: FloorPressurePlate = PLATE_SCENE.instantiate() as FloorPressurePlate
	pl.plate_id = pid
	pl.position = pos
	add_child(pl)
	return pl


func _spawn_push_block(pos: Vector2) -> PushRuneBlock:
	var blk: PushRuneBlock = BLOCK_SCENE.instantiate() as PushRuneBlock
	blk.position = pos
	_ysort.add_child(blk)
	return blk


func _spawn_pickups_and_crates(
	shard_spots: Array[Vector2],
	crate_spots: Array[Vector2],
	elixir_spots: Array[Vector2]
) -> void:
	for sp: Vector2 in shard_spots:
		var sh: CoreShardPickup = SHARD_SCENE.instantiate() as CoreShardPickup
		sh.position = sp
		_ysort.add_child(sh)
	for i: int in range(crate_spots.size()):
		var cr: DestructibleCrate = CRATE_SCENE.instantiate() as DestructibleCrate
		cr.position = crate_spots[i]
		cr.drop_elixir = (i % 2 == 1)
		_ysort.add_child(cr)
	for ep: Vector2 in elixir_spots:
		var el: HealingElixirPickup = ELIXIR_SCENE.instantiate() as HealingElixirPickup
		el.position = ep
		_ysort.add_child(el)


func _spawn_halo_list(lights: Array[Dictionary]) -> void:
	for item: Dictionary in lights:
		var h: Sprite2D = Sprite2D.new()
		h.texture = HALO_TEX
		h.position = item["pos"] as Vector2
		h.modulate = item["col"] as Color
		h.z_index = 6
		add_child(h)
		_halos.append(h)


func _build_painted_world(tex: Texture2D) -> void:
	var bg: Sprite2D = Sprite2D.new()
	bg.name = "PaintedMap"
	bg.texture = tex
	bg.centered = false
	bg.z_index = -5
	add_child(bg)


func _build_world_collisions(rects: Array[Rect2]) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "WorldCollisions"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for r: Rect2 in rects:
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		var rect_shape: RectangleShape2D = RectangleShape2D.new()
		rect_shape.size = r.size
		shape_node.shape = rect_shape
		shape_node.position = r.position + r.size * 0.5
		body.add_child(shape_node)


func _apply_pending_save() -> void:
	if GameManager.pending_save_data.is_empty():
		return
	var data: Dictionary = GameManager.pending_save_data
	if data.has("pos_x") and data.has("pos_y"):
		var sp: Vector2 = _get_spawn_pos()
		_player.position = Vector2(
			float(data.get("pos_x", sp.x)), float(data.get("pos_y", sp.y))
		)
		_camera.set_target(_player)
	if data.has("player_hp"):
		_player.health_component.set_current_hp(int(data.get("player_hp", 100)))
	GameManager.pending_save_data = {}


func _save_current_progress() -> void:
	if _player == null:
		return
	var slot_i: int = GameManager.active_save_slot
	var payload: Dictionary = GameManager.build_save_payload(
		_player.health_component.current_hp, _player.position
	)
	var ok: bool = SaveManager.save_slot(slot_i, payload)
	if ok:
		EventBus.save_notification_requested.emit(
			"Progresso salvo atomicamente (Slot %d), HP e Frasco restaurados!" % (slot_i + 1)
		)
