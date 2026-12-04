extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/forja_ferro_map.png")
const BGM_FORJA: AudioStream = preload("res://src/assets/music/bgm_forja.ogg")
const BGM_BOSS: AudioStream = preload("res://src/assets/music/bgm_dragon_battle.ogg")
const VAELOR_TEX: Texture2D = preload("res://src/assets/sprites/vaelor_sprite.png")
const VESPER_TEX: Texture2D = preload("res://src/assets/sprites/vesper_sprite.png")
const LORIAN_TEX: Texture2D = preload("res://src/assets/sprites/lorian_sprite.png")
const ZEALOT_TEX: Texture2D = preload("res://src/assets/sprites/eclipse_zealot_sprite.png")
const CALDRIS_TEX: Texture2D = preload("res://src/assets/sprites/caldris_sprite.png")
const WARDEN_TEX: Texture2D = preload("res://src/assets/sprites/ash_warden_sprite.png")
const BOSS_SCENE: PackedScene = preload("res://src/entities/enemies/campaign_boss.tscn")
const SFX_BLAST: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")

var _ambush_started: bool = false
var _vaelor_npc: StoryNpc = null
var _vesper_npc: StoryNpc = null
var _lorian_npc: StoryNpc = null


func _get_region_id() -> String:
	return "forja_ferro"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_FORJA


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 446.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(288.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(480.0, 434.0)


func _get_forge_pos() -> Vector2:
	return Vector2(182.0, 424.0)


func _get_ambient_tint() -> Color:
	return Color(1.0, 0.92, 0.88, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 56.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 90.0, 512.0),
		Rect2(678.0, 0.0, 90.0, 512.0),
		Rect2(90.0, 224.0, 184.0, 116.0),
		Rect2(494.0, 224.0, 184.0, 116.0),
	]


func _spawn_region_content() -> void:
	if not GameManager.get_flag("forja_done"):
		_vaelor_npc = _spawn_story_npc(
			"vaelor_ambush",
			Vector2(384.0, 118.0),
			VAELOR_TEX,
			"[E] Enfrentar Vaelor",
			_on_npc_interacted
		)
		_vesper_npc = _spawn_story_npc(
			"vesper_turn",
			Vector2(326.0, 134.0),
			VESPER_TEX,
			"[E] Vesper",
			_on_npc_interacted
		)
		_lorian_npc = _spawn_story_npc(
			"lorian_captive",
			Vector2(442.0, 134.0),
			LORIAN_TEX,
			"[E] Lorian",
			_on_npc_interacted,
			true
		)

	var zealot_spots: Array[Vector2] = [
		Vector2(324.0, 358.0),
		Vector2(444.0, 358.0),
		Vector2(384.0, 276.0),
		Vector2(256.0, 168.0),
		Vector2(512.0, 168.0),
	]
	for idx_z: int in range(zealot_spots.size()):
		var arch: FrostWraith.Archetype = (
			FrostWraith.Archetype.BLINK_ASSASSIN
			if idx_z % 2 == 0
			else FrostWraith.Archetype.RANGED_CASTER
		)
		_spawn_archetype_enemy(zealot_spots[idx_z], ZEALOT_TEX, 74, 16, 66.0, arch)

	_spawn_story_npc(
		"captive_smith",
		Vector2(598.0, 412.0),
		CALDRIS_TEX,
		"[E] Ferreiro Cativo",
		_on_npc_interacted,
		true
	)
	_spawn_zone_doorway(
		"fornalha_oculta",
		Vector2(632.0, 456.0),
		"[E] Fornalha Oculta",
		Color(1.0, 0.56, 0.24, 1.0)
	)
	if not GameManager.progression.defeated_elites.has("hunt_06"):
		_spawn_archetype_enemy(
			Vector2(588.0, 134.0),
			WARDEN_TEX,
			195,
			19,
			68.0,
			FrostWraith.Archetype.ELITE_CAPTAIN,
			"hunt_06",
			Color(1.0, 0.44, 0.24, 1.0)
		)
	_spawn_lore_tablet("codex_14", Vector2(142.0, 134.0))
	_spawn_lore_tablet("codex_15", Vector2(614.0, 344.0))
	EventBus.elite_defeated.connect(_on_forja_elite)

	_spawn_pickups_and_crates(
		[
			Vector2(154.0, 384.0),
			Vector2(614.0, 384.0),
			Vector2(198.0, 128.0),
			Vector2(570.0, 128.0),
		],
		[Vector2(246.0, 410.0), Vector2(548.0, 410.0)],
		[Vector2(154.0, 164.0), Vector2(614.0, 164.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(384.0, 126.0), "col": Color(0.98, 0.24, 0.42, 0.42)},
		{"pos": Vector2(182.0, 412.0), "col": Color(1.0, 0.72, 0.28, 0.36)},
		{"pos": Vector2(480.0, 418.0), "col": Color(0.32, 0.92, 1.0, 0.34)},
	])


func _spawn_ambient_particles() -> void:
	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.position = Vector2(float(WORLD_W) * 0.5, float(WORLD_H))
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, 24.0)
	sparks.direction = Vector2(0.1, -1.0)
	sparks.spread = 22.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = 24.0
	sparks.initial_velocity_max = 46.0
	sparks.amount = 48
	sparks.lifetime = 8.0
	sparks.preprocess = 4.0
	sparks.scale_amount_min = 1.0
	sparks.scale_amount_max = 2.0
	sparks.color = Color(1.0, 0.48, 0.22, 0.55)
	sparks.z_index = 14
	add_child(sparks)


func _on_region_ready() -> void:
	if GameManager.get_flag("forja_done"):
		EventBus.objective_updated.emit(
			"Suba ao Trono das Brumas pelo Portal Warp para encontrar Solvyrn!"
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	else:
		EventBus.objective_updated.emit(
			"Incursao contra a Ordem do Eclipse: avance ao patio norte da Forja!"
		)
		EventBus.objective_target_changed.emit(Vector2(384.0, 118.0), true)


func _on_forja_elite(hunt_id: String) -> void:
	if hunt_id == "hunt_06":
		GameManager.progression.complete_quest("q09", GameManager.story_flags)


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "captive_smith":
		var was_q09: bool = GameManager.get_flag("q09_done")
		if not was_q09:
			GameManager.progression.start_quest("q09")
		EventBus.dialogue_requested.emit(DialogueActsLate.act3_forja_smiths(was_q09))
		return
	if _ambush_started or GameManager.get_flag("forja_done"):
		return
	_ambush_started = true
	var lines: Array[Dictionary] = [
		{
			"speaker": "Vaelor, o Mascara-Carmesim",
			"portrait": "vaelor",
			"text": (
				"Bem-vindo a Forja de Ferro, garoto da cicatriz. Faz doze anos "
				+ "desde o Reator Norte... e o destino ainda traz voce ate minha lamina."
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Era voce no Reator Norte! Solte o Lorian agora — Vesper, cubra "
				+ "o flanco direito!"
			),
		},
		{
			"speaker": "Vaelor, o Mascara-Carmesim",
			"portrait": "vaelor",
			"text": (
				"Ah, minha pequena espia... ECLIPSE: DESPERTAR SELO RUBI! "
				+ "Mostre ao batedor de quem voce realmente recebe ordens, Vesper."
			),
		},
		{
			"speaker": "Vesper",
			"portrait": "vesper",
			"text": (
				"N-nao... minha cabeca... Kaelen, corra! Ele... gravou um selo "
				+ "mental em mim antes mesmo das Dunas... eu nao consigo parar meu corpo!"
			),
		},
		{
			"speaker": "Lorian",
			"portrait": "lorian",
			"text": (
				"Vesper?! Argh! A marca da coroa esta me prendendo! Kaelen... "
				+ "ele disse que eu sou um clone receptaculo de Valkharon!"
			),
		},
		{
			"speaker": "Vaelor, o Mascara-Carmesim",
			"portrait": "vaelor",
			"text": (
				"Exato! O receptaculo vem comigo. Sobreviva a minha Vanguarda "
				+ "Carmesim se puder, Kaelen!"
			),
		},
	]
	EventBus.dialogue_finished.connect(_start_vaelor_skirmish, CONNECT_ONE_SHOT)
	EventBus.dialogue_requested.emit(lines)


func _start_vaelor_skirmish() -> void:
	EventBus.sfx_requested.emit(SFX_BLAST, 0.0)
	EventBus.camera_shake_requested.emit(5.0, 0.35)
	if is_instance_valid(_vaelor_npc):
		_vaelor_npc.queue_free()
	if is_instance_valid(_vesper_npc):
		_vesper_npc.queue_free()
	if is_instance_valid(_lorian_npc):
		_lorian_npc.queue_free()

	EventBus.music_requested.emit(BGM_BOSS, 0.5)
	var boss: CampaignBoss = BOSS_SCENE.instantiate() as CampaignBoss
	boss.boss_id = "vaelor_ambush"
	boss.display_name = "Vaelor (Emboscada)"
	boss.max_hp_value = 260
	boss.attack_damage = 16
	boss.move_speed = 82.0
	boss.total_phases = 2
	boss.phase2_title = "VAELOR: SELO DO ECLIPSE!"
	boss.boss_texture = VAELOR_TEX
	boss.bolt_tint = Color(1.0, 0.28, 0.44, 1.0)
	boss.aura_color = Color(0.95, 0.20, 0.38, 1.0)
	boss.score_reward = 180
	boss.position = Vector2(384.0, 124.0)
	boss.boss_finished.connect(_on_vaelor_retreated)
	_ysort.add_child(boss)


func _on_vaelor_retreated(_id: String) -> void:
	GameManager.set_flag("eclipse_ambush", true)
	GameManager.set_flag("forja_done", true)
	GameManager.unlock_region("trono_brumas")
	EventBus.music_requested.emit(BGM_FORJA, 1.0)
	var aftermath: Array[Dictionary] = [
		{
			"speaker": "Vaelor, o Mascara-Carmesim",
			"portrait": "vaelor",
			"text": (
				"Impressionante... seu Terceiro Despertar cresceu. Mas ja tenho "
				+ "Lorian e Vesper. Recuando para a Fenda!"
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Maldito! Ele levou Lorian e condicionou Vesper... Como Sir Caldris "
				+ "escreveu, so Solvyrn no Trono das Brumas pode me dar o poder "
				+ "para resgata-los!"
			),
		},
	]
	EventBus.dialogue_requested.emit(aftermath)
	EventBus.banner_requested.emit(
		"TRONO DAS BRUMAS DESBLOQUEADO!",
		"Use o Portal Warp para subir ao pico do dragao anciao Solvyrn!",
		4.0
	)
	EventBus.objective_updated.emit(
		"Viaje ao Trono das Brumas pelo Portal Warp para encontrar Solvyrn."
	)
	EventBus.objective_target_changed.emit(_get_warp_pos(), true)
