extends Node2D

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/geada_rubra_map.png")
const HALO_TEX: Texture2D = preload("res://src/assets/sprites/glow_halo.png")
const BGM_EXPLORE: AudioStream = preload("res://src/assets/music/bgm_geada_rubra.ogg")
const BGM_BOSS: AudioStream = preload("res://src/assets/music/bgm_dragon_battle.ogg")
const AMB_BLIZZARD: AudioStream = preload("res://src/assets/music/amb_blizzard.ogg")
const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const WRAITH_SCENE: PackedScene = preload(
	"res://src/entities/enemies/frost_wraith/frost_wraith.tscn"
)
const STALKER_SCENE: PackedScene = preload(
	"res://src/entities/enemies/act1/glacial_stalker.tscn"
)
const ARCHER_SCENE: PackedScene = preload("res://src/entities/enemies/act1/rime_archer.tscn")
const GOLEM_SCENE: PackedScene = preload("res://src/entities/enemies/act1/frost_golem.tscn")
const CHANTER_SCENE: PackedScene = preload("res://src/entities/enemies/act1/rune_chanter.tscn")
const KRAVOK_SCENE: PackedScene = preload("res://src/entities/enemies/kravok_veyr/kravok_veyr.tscn")
const ALDRIC_SCENE: PackedScene = preload("res://src/entities/npcs/aldric/aldric_npc.tscn")
const CHECKPOINT_SCENE: PackedScene = preload("res://src/world/checkpoint_crystal.tscn")
const WARP_SCENE: PackedScene = preload("res://src/world/warp_portal.tscn")
const FORGE_SCENE: PackedScene = preload("res://src/world/forge_anvil.tscn")
const WORD_WALL_SCENE: PackedScene = preload("res://src/world/word_wall.tscn")
const SHARD_SCENE: PackedScene = preload("res://src/world/core_shard_pickup.tscn")
const CRATE_SCENE: PackedScene = preload("res://src/world/destructible_crate.tscn")
const ELIXIR_SCENE: PackedScene = preload("res://src/world/healing_elixir_pickup.tscn")
const LORE_SCENE: PackedScene = preload("res://src/world/lore_tablet.tscn")
const DOOR_SCENE: PackedScene = preload("res://src/world/puzzles/zone_doorway.tscn")
const MERCHANT_SCENE: PackedScene = preload("res://src/world/merchant_npc.tscn")
const STORY_NPC_SCENE: PackedScene = preload("res://src/entities/npcs/story_npc.tscn")
const ALDRIC_TEX: Texture2D = preload("res://src/assets/sprites/aldric_sprite.png")
const HUD_SCENE: PackedScene = preload("res://src/ui/hud.tscn")
const PAUSE_SCENE: PackedScene = preload("res://src/ui/pause_menu.tscn")
const WORLD_MAP_SCENE: PackedScene = preload("res://src/ui/world_map_overlay.tscn")
const JOURNAL_SCENE: PackedScene = preload("res://src/ui/journal_overlay.tscn")

const WORLD_W: int = 768
const WORLD_H: int = 512
const SPAWN_POS: Vector2 = Vector2(368.0, 428.0)
const ALDRIC_POS: Vector2 = Vector2(292.0, 404.0)
const WORD_WALL_POS: Vector2 = Vector2(384.0, 82.0)

var _player: Player
var _camera: PixelCamera
var _ysort: Node2D
var _halos: Array[Sprite2D] = []
var _halo_time: float = 0.0
var _boss_spawned: bool = false
var _storm_tint: CanvasModulate
var _gallery_enemies: Array[Act1EnemyBase] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_painted_world()
	_build_world_collisions()

	_ysort = Node2D.new()
	_ysort.name = "YSortRoot"
	_ysort.y_sort_enabled = true
	add_child(_ysort)

	var vfx: VfxSpawner = VfxSpawner.new()
	vfx.name = "VfxSpawner"
	add_child(vfx)

	_storm_tint = CanvasModulate.new()
	_storm_tint.color = Color(0.97, 0.98, 1.0, 1.0)
	add_child(_storm_tint)

	_spawn_entities()
	_spawn_light_halos()
	_spawn_snow_particles()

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

	GameManager.current_region_id = "geada_rubra"
	GameManager.unlock_region("geada_rubra")
	_apply_pending_save()
	EventBus.region_changed.emit("geada_rubra", "Geada Rubra")
	EventBus.score_changed.emit(GameManager.score)
	EventBus.music_requested.emit(BGM_EXPLORE, 0.8)
	EventBus.ambience_requested.emit(AMB_BLIZZARD, 1.0)
	EventBus.boss_defeated.connect(_on_boss_defeated)

	if GameManager.dragon_repelled:
		EventBus.objective_updated.emit("Ato I concluido! Fale com o Sabio Aldric.")
		EventBus.objective_target_changed.emit(ALDRIC_POS, true)
	elif GameManager.rune_word_learned:
		EventBus.objective_updated.emit("Repila Kravok-Veyr na arena ao norte!")
		EventBus.objective_target_changed.emit(WORD_WALL_POS, true)
	else:
		EventBus.objective_updated.emit("Fale com Sabio Aldric ou explore a mina.")
		EventBus.objective_target_changed.emit(WORD_WALL_POS, true)


func _process(delta: float) -> void:
	_halo_time += delta
	for i: int in range(_halos.size()):
		var h: Sprite2D = _halos[i]
		var pulse: float = 0.88 + 0.14 * sin(_halo_time * 3.0 + float(i) * 1.1)
		h.scale = Vector2(pulse, pulse)


func _build_painted_world() -> void:
	var bg: Sprite2D = Sprite2D.new()
	bg.name = "PaintedMap"
	bg.texture = MAP_TEX
	bg.centered = false
	bg.z_index = -5
	add_child(bg)


func _build_world_collisions() -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "WorldCollisions"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	# Contornos poligonais fieis a cada casa, penhasco congelado, lago, pinheiro e caverna (768x512)
	var polygons: Array[PackedVector2Array] = [
		# Paredao glacial norte (contornando a caverna e abrindo o portico da Mina no centro)
		PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(768.0, 0.0), Vector2(768.0, 168.0),
			Vector2(692.0, 146.0), Vector2(656.0, 108.0), Vector2(598.0, 92.0),
			Vector2(452.0, 86.0), Vector2(422.0, 74.0), Vector2(346.0, 74.0),
			Vector2(316.0, 86.0), Vector2(170.0, 92.0), Vector2(112.0, 108.0),
			Vector2(76.0, 146.0), Vector2(0.0, 168.0),
		]),
		# Bordas laterais e sul
		PackedVector2Array([
			Vector2(0.0, 168.0), Vector2(18.0, 168.0), Vector2(18.0, 512.0), Vector2(0.0, 512.0),
		]),
		PackedVector2Array([
			Vector2(750.0, 168.0), Vector2(768.0, 168.0),
			Vector2(768.0, 512.0), Vector2(750.0, 512.0),
		]),
		PackedVector2Array([
			Vector2(0.0, 502.0), Vector2(768.0, 502.0), Vector2(768.0, 516.0), Vector2(0.0, 516.0),
		]),
		# Penhasco e lago congelado oeste (deixando a estrada central curva totalmente livre)
		PackedVector2Array([
			Vector2(18.0, 184.0), Vector2(138.0, 192.0), Vector2(354.0, 196.0),
			Vector2(362.0, 232.0), Vector2(340.0, 274.0), Vector2(262.0, 276.0),
			Vector2(198.0, 256.0), Vector2(18.0, 256.0),
		]),
		# Penhasco e lago congelado leste (contornando os trilhos e a encosta)
		PackedVector2Array([
			Vector2(436.0, 196.0), Vector2(624.0, 192.0), Vector2(750.0, 184.0),
			Vector2(750.0, 286.0), Vector2(614.0, 286.0), Vector2(546.0, 266.0),
			Vector2(452.0, 262.0), Vector2(428.0, 224.0),
		]),
		# Casa Noroeste da vila + bosque de pinheiros
		PackedVector2Array([
			Vector2(18.0, 262.0), Vector2(118.0, 264.0), Vector2(138.0, 312.0),
			Vector2(124.0, 358.0), Vector2(34.0, 360.0), Vector2(18.0, 336.0),
		]),
		# Casa Central-Oeste + cerca de madeira
		PackedVector2Array([
			Vector2(194.0, 274.0), Vector2(274.0, 276.0), Vector2(282.0, 322.0),
			Vector2(266.0, 356.0), Vector2(198.0, 354.0), Vector2(188.0, 314.0),
		]),
		# Casa Sudoeste
		PackedVector2Array([
			Vector2(92.0, 412.0), Vector2(174.0, 416.0), Vector2(186.0, 464.0),
			Vector2(168.0, 496.0), Vector2(96.0, 494.0), Vector2(84.0, 452.0),
		]),
		# Casa Leste (telhado duplo nevado)
		PackedVector2Array([
			Vector2(488.0, 318.0), Vector2(574.0, 316.0), Vector2(616.0, 354.0),
			Vector2(610.0, 404.0), Vector2(492.0, 406.0), Vector2(482.0, 362.0),
		]),
		# Casa Sudeste
		PackedVector2Array([
			Vector2(468.0, 444.0), Vector2(558.0, 444.0), Vector2(568.0, 502.0),
			Vector2(460.0, 502.0),
		]),
		# Cabana extrema leste + pinheiros
		PackedVector2Array([
			Vector2(704.0, 326.0), Vector2(750.0, 326.0), Vector2(750.0, 434.0),
			Vector2(704.0, 424.0), Vector2(698.0, 368.0),
		]),
	]
	for poly: PackedVector2Array in polygons:
		var p_node: CollisionPolygon2D = CollisionPolygon2D.new()
		p_node.polygon = poly
		body.add_child(p_node)


func _spawn_entities() -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	_player.add_to_group(&"player")
	_player.position = SPAWN_POS
	_player.scale = Vector2(0.86, 0.86)
	_ysort.add_child(_player)

	_camera = PixelCamera.new()
	_camera.name = "PixelCamera"
	add_child(_camera)
	_camera.set_world_bounds(WORLD_W, WORLD_H)
	_camera.set_target(_player)
	_camera.make_current()

	var aldric: AldricNpc = ALDRIC_SCENE.instantiate() as AldricNpc
	aldric.position = ALDRIC_POS
	_ysort.add_child(aldric)

	var checkpoint: CheckpointCrystal = CHECKPOINT_SCENE.instantiate() as CheckpointCrystal
	checkpoint.position = Vector2(442.0, 412.0)
	checkpoint.save_triggered.connect(_save_current_progress)
	_ysort.add_child(checkpoint)

	var warp: WarpPortal = WARP_SCENE.instantiate() as WarpPortal
	warp.position = Vector2(404.0, 462.0)
	warp.requires_act1_done = true
	_ysort.add_child(warp)

	var forge: ForgeAnvil = FORGE_SCENE.instantiate() as ForgeAnvil
	forge.position = Vector2(256.0, 404.0)
	_ysort.add_child(forge)

	var wall: WordWall = WORD_WALL_SCENE.instantiate() as WordWall
	wall.position = WORD_WALL_POS
	wall.wall_awakened.connect(_on_word_wall_awakened)
	_ysort.add_child(wall)

	var tablet: LoreTablet = LORE_SCENE.instantiate() as LoreTablet
	tablet.codex_id = "codex_01"
	tablet.position = Vector2(548.0, 424.0)
	_ysort.add_child(tablet)

	var tablet2: LoreTablet = LORE_SCENE.instantiate() as LoreTablet
	tablet2.codex_id = "codex_04"
	tablet2.position = Vector2(188.0, 128.0)
	_ysort.add_child(tablet2)

	var doran: StoryNpc = STORY_NPC_SCENE.instantiate() as StoryNpc
	doran.npc_id = "doran_miner"
	doran.position = Vector2(598.0, 444.0)
	doran.sprite_texture = ALDRIC_TEX
	doran.prompt_text = "[E] Capataz Doran"
	doran.flip_horizontal = true
	doran.interacted.connect(_on_doran_interacted)
	_ysort.add_child(doran)

	if not GameManager.VERTICAL_SLICE_MODE:
		var crypt_door: ZoneDoorway = DOOR_SCENE.instantiate() as ZoneDoorway
		crypt_door.target_region_id = "cripta_glacial"
		crypt_door.prompt_text = "[E] Cripta Glacial"
		crypt_door.accent_color = Color(0.45, 0.94, 1.0, 1.0)
		crypt_door.position = Vector2(674.0, 464.0)
		_ysort.add_child(crypt_door)

	var merch: MerchantNpc = MERCHANT_SCENE.instantiate() as MerchantNpc
	merch.merchant_name = "Mercador Orin"
	merch.allow_boss_rush = false
	merch.position = Vector2(496.0, 434.0)
	_ysort.add_child(merch)

	var crate_spots: Array[Vector2] = [
		Vector2(228.0, 422.0),
		Vector2(468.0, 424.0),
		Vector2(180.0, 152.0),
		Vector2(588.0, 152.0),
	]
	for idx: int in range(crate_spots.size()):
		var crate: DestructibleCrate = CRATE_SCENE.instantiate() as DestructibleCrate
		crate.position = crate_spots[idx]
		crate.drop_elixir = (idx == 1 or idx == 3)
		_ysort.add_child(crate)

	var elixir_spots: Array[Vector2] = [Vector2(146.0, 134.0), Vector2(624.0, 134.0)]
	for ep: Vector2 in elixir_spots:
		var el: HealingElixirPickup = ELIXIR_SCENE.instantiate() as HealingElixirPickup
		el.position = ep
		_ysort.add_child(el)

	# Encontros taticos do Ato I (Geada Rubra):
	# 1) Passagem da estrada nevada: Espreitador + Arqueiro cobrindo o corredor
	_spawn_act1_enemy(STALKER_SCENE, Vector2(388.0, 290.0))
	_spawn_act1_enemy(ARCHER_SCENE, Vector2(396.0, 224.0))
	# 2) Flanco Oeste da Mina: Golem Tanque + Cantora de Runas (suporte)
	_spawn_act1_enemy(GOLEM_SCENE, Vector2(246.0, 152.0))
	_spawn_act1_enemy(CHANTER_SCENE, Vector2(198.0, 146.0))
	# 3) Flanco Leste da Mina: Espreitador + Arqueiro
	_spawn_act1_enemy(STALKER_SCENE, Vector2(522.0, 154.0))
	_spawn_act1_enemy(ARCHER_SCENE, Vector2(566.0, 146.0))

	if (
		not GameManager.VERTICAL_SLICE_MODE
		and GameManager.get_flag("act1_done")
		and not GameManager.progression.defeated_elites.has("hunt_01")
	):
		var vorag: FrostWraith = WRAITH_SCENE.instantiate() as FrostWraith
		vorag.position = Vector2(626.0, 146.0)
		vorag.configure_variant(null, 155, 16, 68.0, Color(1.0, 0.52, 0.62, 1.0))
		vorag.configure_archetype(FrostWraith.Archetype.ELITE_CAPTAIN, 180, 75, "hunt_01")
		_ysort.add_child(vorag)

	var shard_spots: Array[Vector2] = [
		Vector2(178.0, 386.0),
		Vector2(640.0, 434.0),
		Vector2(388.0, 240.0),
		Vector2(290.0, 118.0),
		Vector2(478.0, 118.0),
	]
	for sp: Vector2 in shard_spots:
		var sh: CoreShardPickup = SHARD_SCENE.instantiate() as CoreShardPickup
		sh.position = sp
		_ysort.add_child(sh)


func _spawn_light_halos() -> void:
	# Soft warm glow over painted village amber lanterns + cyan glow over crystal & archway
	var lights: Array[Dictionary] = [
		{"pos": Vector2(168.0, 318.0), "col": Color(1.0, 0.72, 0.28, 0.34)},
		{"pos": Vector2(348.0, 354.0), "col": Color(1.0, 0.72, 0.28, 0.34)},
		{"pos": Vector2(226.0, 434.0), "col": Color(1.0, 0.72, 0.28, 0.34)},
		{"pos": Vector2(422.0, 452.0), "col": Color(1.0, 0.72, 0.28, 0.34)},
		{"pos": Vector2(474.0, 386.0), "col": Color(1.0, 0.72, 0.28, 0.34)},
		{"pos": Vector2(692.0, 376.0), "col": Color(1.0, 0.72, 0.28, 0.34)},
		{"pos": Vector2(442.0, 396.0), "col": Color(0.32, 0.90, 1.0, 0.36)},
	]
	for item: Dictionary in lights:
		var h: Sprite2D = Sprite2D.new()
		h.texture = HALO_TEX
		h.position = item["pos"] as Vector2
		h.modulate = item["col"] as Color
		h.z_index = 6
		add_child(h)
		_halos.append(h)


func _spawn_snow_particles() -> void:
	var snow: CPUParticles2D = CPUParticles2D.new()
	snow.name = "BlizzardParticles"
	snow.position = Vector2(float(WORLD_W) * 0.5, 0.0)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(float(WORLD_W) * 0.55, 20.0)
	snow.direction = Vector2(-0.35, 1.0)
	snow.spread = 14.0
	snow.gravity = Vector2.ZERO
	snow.initial_velocity_min = 22.0
	snow.initial_velocity_max = 38.0
	snow.amount = 56
	snow.lifetime = 12.0
	snow.preprocess = 6.0
	snow.scale_amount_min = 1.0
	snow.scale_amount_max = 2.0
	snow.color = Color(0.90, 0.96, 1.0, 0.48)
	snow.z_index = 15
	add_child(snow)


func _apply_pending_save() -> void:
	if GameManager.pending_save_data.is_empty():
		return
	var data: Dictionary = GameManager.pending_save_data
	if data.has("pos_x") and data.has("pos_y"):
		_player.position = Vector2(
			float(data.get("pos_x", SPAWN_POS.x)), float(data.get("pos_y", SPAWN_POS.y))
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


func _on_word_wall_awakened() -> void:
	if _boss_spawned or GameManager.dragon_repelled:
		return
	_boss_spawned = true
	EventBus.objective_updated.emit(
		"Kravok-Veyr despertou! Ative [L/Q] 3o Despertar!"
	)
	var intro_lines: Array[Dictionary] = [
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Argh! As runas queimam no meu braco... um lampejo! Uma mascara "
				+ "carmesim no meio das chamas do Reator Norte — eu lembro agora!"
			),
		},
		{
			"speaker": "Kravok-Veyr",
			"portrait": "kravok",
			"text": (
				"DOVAH-KHOR! O eco do Chifre Partido acorda num mortal... "
				+ "o selo glacial se rompeu e a Voz retorna a Vaelareth!"
			),
		},
	]
	EventBus.dialogue_finished.connect(_spawn_kravok_after_dialogue, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(intro_lines)


func _spawn_kravok_after_dialogue() -> void:
	EventBus.music_requested.emit(BGM_BOSS, 0.5)
	if _storm_tint != null:
		var tw: Tween = create_tween()
		tw.tween_property(_storm_tint, "color", Color(0.80, 0.87, 0.99, 1.0), 0.9)
	var boss: KravokVeyr = KRAVOK_SCENE.instantiate() as KravokVeyr
	boss.position = Vector2(384.0, 128.0)
	_ysort.add_child(boss)


func _on_boss_defeated(_boss_name: String) -> void:
	EventBus.music_requested.emit(BGM_EXPLORE, 1.0)
	if _storm_tint != null:
		var tw: Tween = create_tween()
		tw.tween_property(_storm_tint, "color", Color(0.97, 0.98, 1.0, 1.0), 1.2)
	var post_boss_obj: String = (
		"Kravok-Veyr repelido! Fale com Sabio Aldric para concluir a Demo."
		if GameManager.VERTICAL_SLICE_MODE
		else "Kravok-Veyr repelido! Retorne ao Sabio Aldric."
	)
	EventBus.objective_updated.emit(post_boss_obj)
	EventBus.objective_target_changed.emit(ALDRIC_POS, true)


func _spawn_act1_enemy(scene: PackedScene, pos: Vector2) -> Act1EnemyBase:
	var enemy: Act1EnemyBase = scene.instantiate() as Act1EnemyBase
	enemy.position = pos
	_ysort.add_child(enemy)
	_gallery_enemies.append(enemy)
	return enemy


func _on_doran_interacted(_npc_id: String) -> void:
	var done: bool = GameManager.get_flag("q02_done")
	var alive: int = 0
	for enemy: Act1EnemyBase in _gallery_enemies:
		if is_instance_valid(enemy) and not enemy.health_component.is_dead:
			alive += 1
	if not done:
		GameManager.progression.start_quest("q02")
	var ready_turnin: bool = (not done) and (alive == 0)
	EventBus.dialogue_requested.emit(DialogueActsEarly.act1_doran_quest(done, ready_turnin))
	if ready_turnin:
		GameManager.progression.complete_quest("q02", GameManager.story_flags)
