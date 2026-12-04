extends CampaignLevelBase

const MAP_TEX: Texture2D = preload("res://src/assets/sprites/limiar_cinzas_map.png")
const BGM_LIMIAR: AudioStream = preload("res://src/assets/music/bgm_limiar.ogg")
const VESPER_TEX: Texture2D = preload("res://src/assets/sprites/vesper_sprite.png")
const LYRA_TEX: Texture2D = preload("res://src/assets/sprites/lyra_sprite.png")
const VAREK_TEX: Texture2D = preload("res://src/assets/sprites/varek_sprite.png")
const ALDRIC_TEX: Texture2D = preload("res://src/assets/sprites/aldric_sprite.png")
const WARDEN_TEX: Texture2D = preload("res://src/assets/sprites/ash_warden_sprite.png")
const SEAL_TEX: Texture2D = preload("res://src/assets/sprites/eclipse_seal_sprite.png")
const SFX_SYLLABLE: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")
const SFX_BLAST: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")

var _pending_dilemma: String = ""
var _ritual_wave: Array[FrostWraith] = []
var _ritual_in_progress: bool = false
var _vesper_npc: StoryNpc = null


func _get_region_id() -> String:
	return "limiar_cinzas"


func _get_map_texture() -> Texture2D:
	return MAP_TEX


func _get_bgm_stream() -> AudioStream:
	return BGM_LIMIAR


func _get_spawn_pos() -> Vector2:
	return Vector2(384.0, 446.0)


func _get_checkpoint_pos() -> Vector2:
	return Vector2(316.0, 434.0)


func _get_warp_pos() -> Vector2:
	return Vector2(452.0, 434.0)


func _get_forge_pos() -> Vector2:
	return Vector2(384.0, 356.0)


func _get_ambient_tint() -> Color:
	return Color(0.95, 0.90, 0.98, 1.0)


func _get_collision_rects() -> Array[Rect2]:
	return [
		Rect2(0.0, 0.0, 768.0, 52.0),
		Rect2(0.0, 496.0, 768.0, 18.0),
		Rect2(0.0, 0.0, 44.0, 512.0),
		Rect2(724.0, 0.0, 44.0, 512.0),
	]


func _process(delta: float) -> void:
	super._process(delta)
	if _ritual_in_progress:
		var alive: int = 0
		for w: FrostWraith in _ritual_wave:
			if is_instance_valid(w) and not w.health_component.is_dead:
				alive += 1
		if alive == 0:
			_finish_vesper_rescue()


func _spawn_region_content() -> void:
	# West Plaza: Truce Council (Choice 3 — Fate of Solvyrn)
	_spawn_story_npc(
		"truce_council",
		Vector2(206.0, 246.0),
		ALDRIC_TEX,
		"[E] Conselho da Tregua",
		_on_npc_interacted
	)
	_spawn_story_npc(
		"lyra_truce", Vector2(156.0, 260.0), LYRA_TEX, "[E] Chanceler Lyra", _on_npc_interacted
	)
	_spawn_story_npc(
		"varek_truce",
		Vector2(256.0, 260.0),
		VAREK_TEX,
		"[E] Alto-Cmdt. Varek",
		_on_npc_interacted,
		true
	)

	# East Platform: Conditioned Vesper & Eclipse Seal (Choice 2 — Fate of Vesper)
	if GameManager.vesper_fate != "executed":
		_vesper_npc = _spawn_story_npc(
			"vesper_dilemma",
			Vector2(562.0, 246.0),
			VESPER_TEX,
			"[E] Confrontar Vesper",
			_on_npc_interacted,
			true
		)
	var seal_prop: Sprite2D = Sprite2D.new()
	seal_prop.texture = SEAL_TEX
	seal_prop.position = Vector2(616.0, 212.0)
	_ysort.add_child(seal_prop)

	_spawn_zone_doorway(
		"cidadela_eclipse",
		Vector2(656.0, 444.0),
		"[E] Cidadela do Eclipse",
		Color(0.96, 0.28, 0.54, 1.0)
	)

	# Patrol Ash Wardens along northern approach
	var w_spots: Array[Vector2] = [
		Vector2(330.0, 146.0), Vector2(438.0, 146.0), Vector2(562.0, 314.0)
	]
	for idx_l: int in range(w_spots.size()):
		var arch: FrostWraith.Archetype = (
			FrostWraith.Archetype.HEAVY_SLAMMER
			if idx_l == 0
			else FrostWraith.Archetype.RANGED_CASTER
		)
		_spawn_archetype_enemy(w_spots[idx_l], WARDEN_TEX, 88, 18, 68.0, arch)

	_spawn_lore_tablet("codex_21", Vector2(142.0, 172.0))
	_spawn_lore_tablet("codex_22", Vector2(624.0, 152.0))

	_spawn_pickups_and_crates(
		[Vector2(114.0, 376.0), Vector2(654.0, 376.0), Vector2(384.0, 108.0)],
		[Vector2(256.0, 412.0), Vector2(512.0, 412.0)],
		[Vector2(384.0, 248.0), Vector2(562.0, 168.0)]
	)

	_spawn_halo_list([
		{"pos": Vector2(206.0, 236.0), "col": Color(0.98, 0.84, 0.36, 0.36)},
		{"pos": Vector2(562.0, 236.0), "col": Color(0.96, 0.24, 0.46, 0.42)},
		{"pos": Vector2(384.0, 342.0), "col": Color(1.0, 0.72, 0.28, 0.34)},
	])
	EventBus.dialogue_choice_selected.connect(_on_choice_selected)


func _spawn_ambient_particles() -> void:
	var ash: CPUParticles2D = CPUParticles2D.new()
	ash.position = Vector2(float(WORLD_W) * 0.5, 0.0)
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ash.emission_rect_extents = Vector2(float(WORLD_W) * 0.5, 20.0)
	ash.direction = Vector2(-0.3, 1.0)
	ash.spread = 20.0
	ash.gravity = Vector2.ZERO
	ash.initial_velocity_min = 16.0
	ash.initial_velocity_max = 32.0
	ash.amount = 52
	ash.lifetime = 12.0
	ash.preprocess = 6.0
	ash.scale_amount_min = 1.0
	ash.scale_amount_max = 2.0
	ash.color = Color(0.76, 0.62, 0.82, 0.44)
	ash.z_index = 14
	add_child(ash)


func _on_region_ready() -> void:
	_refresh_objective()


func _refresh_objective() -> void:
	if _ritual_in_progress:
		EventBus.objective_updated.emit(
			"Derrote os Guardioes do Eclipse para concluir o ritual e salvar Vesper!"
		)
		return
	var v_done: bool = GameManager.get_flag("vesper_resolved")
	var s_done: bool = GameManager.get_flag("solvyrn_resolved")
	if v_done and s_done:
		GameManager.unlock_region("fenda_vestigio")
		EventBus.objective_updated.emit(
			"Ato V aberto! Use a Forja e viaje a Fenda do Vestigio pelo Portal Warp!"
		)
		EventBus.objective_target_changed.emit(_get_warp_pos(), true)
	elif not v_done:
		EventBus.objective_updated.emit(
			"Decida o destino de Vesper no circulo do Eclipse a leste."
		)
		EventBus.objective_target_changed.emit(Vector2(562.0, 246.0), true)
	else:
		EventBus.objective_updated.emit(
			"Reuna-se no Conselho da Tregua a oeste (dilema de Solvyrn)."
		)
		EventBus.objective_target_changed.emit(Vector2(206.0, 246.0), true)


func _on_npc_interacted(npc_id: String) -> void:
	if npc_id == "vesper_dilemma":
		_open_vesper_dilemma()
	elif npc_id == "truce_council" or npc_id == "lyra_truce" or npc_id == "varek_truce":
		_open_solvyrn_council()


func _open_vesper_dilemma() -> void:
	if _ritual_in_progress:
		return
	if GameManager.get_flag("vesper_resolved"):
		var was_q13: bool = GameManager.get_flag("q13_done")
		if GameManager.vesper_fate == "saved" and not was_q13:
			GameManager.progression.start_quest("q13")
			EventBus.dialogue_finished.connect(_finish_q13, CONNECT_ONE_SHOT)
			EventBus.dialogue_requested.emit(DialogueActsLate.act4_vesper_purge(false))
			return
		var post: Array[Dictionary] = [
			{
				"speaker": "Vesper",
				"portrait": "vesper",
				"text": (
					"O selo rubi se partiu, Kaelen... Obrigada por nao desistir de mim. "
					+ "Na Fenda do Vestigio, vou sabotar o escudo de Vaelor para voce!"
				),
			},
		]
		EventBus.dialogue_requested.emit(post)
		return

	_pending_dilemma = "vesper"
	var lines: Array[Dictionary] = [
		{
			"speaker": "Vesper",
			"portrait": "vesper",
			"text": (
				"Kaelen... fique longe! O selo rubi de Vaelor esta queimando meus "
				+ "pensamentos. Se ele me ordenar de novo, eu vou atacar voce!"
			),
		},
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Tenho a Chave de Ressonancia de Sir Caldris. Posso arriscar o "
				+ "ritual de quebra — mas vai atrair a guarda do Eclipse... ou "
				+ "posso encerrar seu sofrimento agora."
			),
			"choices": [
				{
					"id": "vesper_save",
					"label": "Arriscar o Ritual e Salvar Vesper (Vesper sabota Vaelor no Ato V)",
				},
				{
					"id": "vesper_execute",
					"label": "Executar Vesper e Cortar o Elo do Eclipse",
				},
			],
		},
	]
	EventBus.dialogue_requested.emit(lines)


func _open_solvyrn_council() -> void:
	if GameManager.get_flag("solvyrn_resolved"):
		if not GameManager.get_flag("q15_done"):
			GameManager.progression.start_quest("q15")
			EventBus.dialogue_finished.connect(_finish_q15, CONNECT_ONE_SHOT)
			EventBus.dialogue_requested.emit(DialogueActsLate.act4_three_banners_treaty(false))
			return
		var msg: String = (
			"Voce escolheu poupar Solvyrn. As asas do anciao nos aguardam na Fenda."
			if GameManager.solvyrn_fate == "spared"
			else "Voce escolheu encerrar a era draconica. As frotas humanas marcham consigo."
		)
		var done_lines: Array[Dictionary] = [
			{"speaker": "Sabio Aldric", "portrait": "aldric", "text": msg},
		]
		EventBus.dialogue_requested.emit(done_lines)
		return

	_pending_dilemma = "solvyrn"
	var lines: Array[Dictionary] = [
		{
			"speaker": "Kaelen",
			"portrait": "kaelen",
			"text": (
				"Antes de marcharmos contra Valkharon, todos precisam saber: o Olho "
				+ "Core de Aldric e o reator da Torre foram forjados do chifre "
				+ "quebrado de Solvyrn!"
			),
		},
		{
			"speaker": "Sabio Aldric",
			"portrait": "aldric",
			"text": (
				"...E verdade. Os Sete Sabios selaram o Pacto do Chifre Quebrado "
				+ "para derrotar Valkharon ha mil anos — e apagamos a culpa dos livros."
			),
		},
		{
			"speaker": "Alto-Comandante Varek",
			"portrait": "varek",
			"text": (
				"Um pacto de sangue com um dragao?! Enquanto Solvyrn viver, a era "
				+ "dos dragoes nunca acabara. Execute a fera e uniremos Solaria e Noctis!"
			),
		},
		{
			"speaker": "Chanceler Lyra de Solaria",
			"portrait": "lyra",
			"text": (
				"Solvyrn traiu Valkharon para nos salvar — mata-lo agora e repetir "
				+ "a hipocrisia da Torre! A decisao e sua, portador do 3o Despertar:"
			),
			"choices": [
				{
					"id": "solvyrn_spare",
					"label": "Poupar Solvyrn (Aliado draconico enfraquece Valkharon no Ato V)",
				},
				{
					"id": "solvyrn_execute",
					"label": "Executar Solvyrn (Encerrar era draconica +150 Core das nacoes)",
				},
			],
		},
	]
	EventBus.dialogue_requested.emit(lines)


func _on_choice_selected(choice_id: String) -> void:
	if _pending_dilemma == "vesper":
		_pending_dilemma = ""
		if choice_id == "vesper_save":
			_start_vesper_ritual()
		elif choice_id == "vesper_execute":
			GameManager.vesper_fate = "executed"
			GameManager.set_flag("vesper_resolved", true)
			EventBus.sfx_requested.emit(SFX_BLAST, 0.0)
			EventBus.camera_shake_requested.emit(5.0, 0.35)
			if is_instance_valid(_vesper_npc):
				_vesper_npc.queue_free()
			EventBus.banner_requested.emit(
				"ESCOLHA SELADA: VESPER EXECUTADA",
				"O elo do Eclipse foi cortado a ferro e sangue.",
				3.8
			)
			_check_act5_unlock()
	elif _pending_dilemma == "solvyrn":
		_pending_dilemma = ""
		if choice_id == "solvyrn_spare":
			GameManager.solvyrn_fate = "spared"
			GameManager.set_flag("solvyrn_resolved", true)
			EventBus.sfx_requested.emit(SFX_SYLLABLE, 0.0)
			EventBus.banner_requested.emit(
				"ESCOLHA SELADA: SOLVYRN POUPADO",
				"O Asas-de-Cinza voara ao seu lado na Fenda do Vestigio!",
				3.8
			)
			_check_act5_unlock()
		elif choice_id == "solvyrn_execute":
			GameManager.solvyrn_fate = "executed"
			GameManager.set_flag("solvyrn_resolved", true)
			EventBus.sfx_requested.emit(SFX_BLAST, 0.0)
			EventBus.score_changed.emit(GameManager.score + 150)
			EventBus.banner_requested.emit(
				"ESCOLHA SELADA: ERA DRACONICA ENCERRADA",
				"Solaria e Noctis fornecem +150 Core para a marcha final.",
				3.8
			)
			_check_act5_unlock()


func _start_vesper_ritual() -> void:
	_ritual_in_progress = true
	_ritual_wave.clear()
	EventBus.sfx_requested.emit(SFX_BLAST, 0.0)
	EventBus.banner_requested.emit(
		"RITUAL DE QUEBRA INICIADO!",
		"Derrote os 3 Guardioes das Cinzas para libertar Vesper!",
		3.2
	)
	for off: Vector2 in [
		Vector2(492.0, 212.0), Vector2(624.0, 282.0), Vector2(520.0, 308.0)
	]:
		var w: FrostWraith = _spawn_enemy(off, WARDEN_TEX, 68, 17, 70.0)
		_ritual_wave.append(w)
	_refresh_objective()


func _finish_vesper_rescue() -> void:
	_ritual_in_progress = false
	GameManager.vesper_fate = "saved"
	GameManager.set_flag("vesper_resolved", true)
	EventBus.sfx_requested.emit(SFX_SYLLABLE, 0.0)
	EventBus.score_changed.emit(GameManager.score + 120)
	EventBus.banner_requested.emit(
		"VESPER LIBERTADA!",
		"Selo de Vaelor quebrado! Vesper sabotara o escudo dele no Ato V.",
		4.0
	)
	_check_act5_unlock()


func _finish_q13() -> void:
	GameManager.progression.complete_quest("q13", GameManager.story_flags)


func _finish_q15() -> void:
	GameManager.progression.complete_quest("q15", GameManager.story_flags)


func _check_act5_unlock() -> void:
	if GameManager.get_flag("vesper_resolved") and GameManager.get_flag("solvyrn_resolved"):
		GameManager.unlock_region("cidadela_eclipse")
		GameManager.unlock_region("fenda_vestigio")
		EventBus.banner_requested.emit(
			"ATO V ABERTO: CIDADELA E FENDA DO VESTIGIO!",
			"Forje sua lamina final e marche para o confronto definitivo!",
			4.2
		)
	_refresh_objective()
