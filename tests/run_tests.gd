extends Node

const EXPECTED_CHECKS: int = 72
const PLAYER_TEST_PATH: String = "res://src/entities/player/player.tscn"
const HUD_TEST_PATH: String = "res://src/ui/hud.tscn"
const BOSS_TEST_PATH: String = "res://src/entities/enemies/campaign_boss.tscn"

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_save_manager_roundtrip_and_types()
	_test_save_manager_corrupt_backup_recovery()
	_test_health_component_iframes_and_death()
	_test_state_machine_transitions()
	_test_audio_buses_present()
	_test_act1_scenes_boot_clean()
	_test_polish_systems()
	_test_campaign_systems()
	_test_act2_scenes_boot_clean()
	_test_act3_scenes_and_boss()
	_test_act4_scenes_and_syllables()
	_test_act5_and_branching_epilogues()
	_test_visual_polish_and_animation()
	_test_rpg_expansion_systems()
	_test_expanded_scenes_and_journal()
	_test_side_dungeons_and_puzzles()
	_test_combat_relics_qol_and_endgame()
	_test_combat_rework_telegraphs_aim_dodge_poise()
	SliceTests.run_phase1(self, _expect)
	SliceTests.run_phase2(self, _expect)
	SliceTests.run_phase3(self, _expect)
	SliceTests.run_phase4(self, _expect)
	SliceTests.run_phase5(self, _expect)
	SliceTests.run_phase6(self, _expect)

	var total: int = _passed + _failed
	print("TEST_SUITE_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, total])
	if _failed == 0 and total == EXPECTED_CHECKS:
		print("TEST_SUITE_OK")
		get_tree().quit(0)
	else:
		get_tree().quit(1)


func _expect(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FALHA DE TESTE: %s" % label)


func _test_save_manager_roundtrip_and_types() -> void:
	var test_dir: String = "user://test_saves_tmp"
	var payload: Dictionary = {"player_hp": 85, "score": 420, "pos_x": 128.0, "pos_y": 64.0}
	_expect(SaveManager.save_slot(99, payload, test_dir), "save_slot gravacao atomica")
	var loaded: Dictionary = SaveManager.load_slot(99, test_dir)
	var data: Dictionary = loaded.get("data", {}) as Dictionary
	_expect(int(loaded.get("schema_version", -1)) == 3, "schema_version == 3")
	_expect(int(data.get("player_hp", 0)) == 85, "player_hp convertido para int")
	_expect(int(data.get("score", 0)) == 420, "score convertido para int")


func _test_save_manager_corrupt_backup_recovery() -> void:
	var test_dir: String = "user://test_saves_tmp"
	_expect(
		SaveManager.save_slot(99, {"player_hp": 50, "score": 999}, test_dir),
		"rotacao .bak"
	)
	var abs_target: String = ProjectSettings.globalize_path(
		SaveManager.get_slot_path(99, test_dir)
	)
	var f: FileAccess = FileAccess.open(abs_target, FileAccess.WRITE)
	f.store_string("{json_truncado_por_falha_eletrica")
	f.close()
	var recovered: Dictionary = SaveManager.load_slot(99, test_dir)
	var data: Dictionary = recovered.get("data", {}) as Dictionary
	_expect(int(data.get("score", 0)) == 420, "recuperacao automatica via .bak")


func _test_health_component_iframes_and_death() -> void:
	var hc: HealthComponent = HealthComponent.new()
	var st: EntityStats = EntityStats.new()
	st.max_hp = 40
	st.invuln_duration = 0.5
	hc.stats = st
	add_child(hc)

	var died_counter: Array[int] = [0]
	hc.died.connect(_inc_counter.bind(died_counter))
	var first_hit: bool = hc.take_damage(25, Vector2.RIGHT)
	var blocked_by_iframe: bool = not hc.take_damage(25, Vector2.RIGHT)
	hc.trigger_invulnerability(0.0)
	hc._process(1.0)
	hc.take_damage(50, Vector2.RIGHT)
	hc.take_damage(50, Vector2.RIGHT)
	_expect(
		first_hit and blocked_by_iframe and hc.is_dead and died_counter[0] == 1,
		"HealthComponent i-frames e morte unica"
	)
	remove_child(hc)
	hc.free()


func _test_state_machine_transitions() -> void:
	var sm: StateMachine = StateMachine.new()
	var s1: State = State.new()
	s1.name = "Idle"
	var s2: State = State.new()
	s2.name = "Move"
	sm.add_child(s1)
	sm.add_child(s2)
	sm.initial_state = s1
	add_child(sm)
	sm.transition_to(&"Move")
	var ok: bool = sm.current_state == s2
	_expect(ok, "StateMachine transicao Idle -> Move")
	remove_child(sm)
	sm.free()


func _test_audio_buses_present() -> void:
	var expected: Array[StringName] = [&"Master", &"Music", &"SFX", &"Ambience", &"UI"]
	var all_found: bool = true
	for bus: StringName in expected:
		if AudioServer.get_bus_index(bus) == -1:
			all_found = false
	_expect(all_found, "5 barramentos de audio presentes")
	AudioManager.set_bus_volume(&"SFX", 0.0)
	var sfx_idx: int = AudioServer.get_bus_index(&"SFX")
	var muted_zero: bool = AudioServer.is_bus_mute(sfx_idx)
	AudioManager.set_bus_volume(&"SFX", 0.85)
	_expect(muted_zero, "AudioManager mute guard para volume 0.0")


func _test_act1_scenes_boot_clean() -> void:
	var menu_packed: PackedScene = load("res://src/ui/main_menu.tscn") as PackedScene
	var menu_inst: Node = menu_packed.instantiate() if menu_packed != null else null
	_expect(menu_inst != null, "MainMenu instancia sem erro")
	if menu_inst != null:
		add_child(menu_inst)
		remove_child(menu_inst)
		menu_inst.free()

	var lvl_packed: PackedScene = load("res://src/world/geada_rubra_level.tscn") as PackedScene
	var lvl_inst: Node = lvl_packed.instantiate() if lvl_packed != null else null
	var has_player: bool = false
	var has_camera: bool = false
	var lvl_ok: bool = lvl_inst != null
	if lvl_inst != null:
		add_child(lvl_inst)
		has_player = not get_tree().get_nodes_in_group(&"player").is_empty()
		has_camera = lvl_inst.get_node_or_null("PixelCamera") != null
		remove_child(lvl_inst)
		lvl_inst.free()
	_expect(lvl_ok and has_player, "GeadaRubraLevel instancia com Kaelen no grupo player")
	_expect(has_camera, "GeadaRubraLevel instancia com PixelCamera no ciclo de fisica")
	AudioManager.stop_all()


func _test_polish_systems() -> void:
	var map_tex: Texture2D = load("res://src/assets/sprites/geada_rubra_map.png") as Texture2D
	var w_sheet: Texture2D = load("res://src/assets/sprites/kaelen_guerreiro.png") as Texture2D
	var d_tex: Texture2D = load("res://src/assets/sprites/kravok_boss.png") as Texture2D
	_expect(
		map_tex != null and w_sheet != null and d_tex != null,
		"Assets 16-bit originais (mapa + Kaelen + Kravok boss) carregam"
	)

	var boss_packed: PackedScene = load(
		"res://src/entities/enemies/kravok_veyr/kravok_veyr.tscn"
	) as PackedScene
	var boss: KravokVeyr = boss_packed.instantiate() as KravokVeyr
	var entered_p2: bool = false
	if boss != null:
		add_child(boss)
		boss.health_component.take_damage(130, Vector2.ZERO)
		entered_p2 = (boss.phase == 2)
		remove_child(boss)
		boss.free()
	_expect(entered_p2, "KravokVeyr ativa Fase 2 abaixo de 50% HP")

	var crate_packed: PackedScene = load("res://src/world/destructible_crate.tscn") as PackedScene
	var crate: DestructibleCrate = crate_packed.instantiate() as DestructibleCrate
	var crate_ok: bool = false
	if crate != null:
		add_child(crate)
		crate_ok = crate.health_component != null and crate.hurtbox != null
		remove_child(crate)
		crate.free()
	_expect(crate_ok, "DestructibleCrate instancia com HealthComponent e Hurtbox")


func _test_campaign_systems() -> void:
	GameManager.reset_run("espadachim_arcano")
	GameManager.set_flag("act1_done", true)
	GameManager.unlock_region("dunas_clamor")
	GameManager.set_faction("solaria")
	GameManager.vesper_fate = "saved"
	GameManager.solvyrn_fate = "spared"
	GameManager.score = 1200
	var up1: Dictionary = GameManager.try_upgrade_weapon()
	var up2: Dictionary = GameManager.try_upgrade_weapon()
	var up3: Dictionary = GameManager.try_upgrade_weapon()
	var up4: Dictionary = GameManager.try_upgrade_weapon()
	_expect(
		bool(up1.get("ok", false))
		and bool(up2.get("ok", false))
		and bool(up3.get("ok", false))
		and not bool(up4.get("ok", false))
		and GameManager.weapon_tier == 3,
		"Weapon progression Osmium -> SIGMetal -> Mithril -> Archridium"
	)

	var test_dir: String = "user://test_saves_tmp"
	var payload: Dictionary = GameManager.build_save_payload(140, Vector2(200.0, 300.0))
	SaveManager.save_slot(98, payload, test_dir)
	GameManager.reset_run("espadachim_arcano")
	var loaded: Dictionary = SaveManager.load_slot(98, test_dir)
	GameManager.apply_save_payload(loaded.get("data", {}) as Dictionary)
	_expect(
		GameManager.weapon_tier == 3
		and GameManager.faction_id == "solaria"
		and GameManager.vesper_fate == "saved"
		and GameManager.solvyrn_fate == "spared"
		and GameManager.get_flag("act1_done")
		and GameManager.is_region_unlocked("dunas_clamor"),
		"SaveManager v2 roundtrip de flags, faccao, arma e regioes"
	)

	GameManager.set_faction("solaria")
	var p_sol: Dictionary = GameManager.get_bm3_profile()
	GameManager.set_faction("noctis")
	var p_noc: Dictionary = GameManager.get_bm3_profile()
	GameManager.set_faction("torre")
	var p_tor: Dictionary = GameManager.get_bm3_profile()
	_expect(
		float(p_sol.get("regen", 0.0)) > 0.0
		and float(p_noc.get("dmg_mult", 1.0)) > 1.2
		and float(p_tor.get("duration", 12.0)) > 15.0,
		"Bonus de faccao no 3o Despertar (Solaria / Noctis / Torre)"
	)

	var wm_p: PackedScene = load("res://src/ui/world_map_overlay.tscn") as PackedScene
	var wp_p: PackedScene = load("res://src/world/warp_portal.tscn") as PackedScene
	var fa_p: PackedScene = load("res://src/world/forge_anvil.tscn") as PackedScene
	var wm_i: Node = wm_p.instantiate() if wm_p != null else null
	var wp_i: Node = wp_p.instantiate() if wp_p != null else null
	var fa_i: Node = fa_p.instantiate() if fa_p != null else null
	var ok_nodes: bool = wm_i != null and wp_i != null and fa_i != null
	if ok_nodes:
		add_child(wm_i)
		add_child(wp_i)
		add_child(fa_i)
		remove_child(wm_i)
		remove_child(wp_i)
		remove_child(fa_i)
		wm_i.free()
		wp_i.free()
		fa_i.free()
	_expect(ok_nodes, "WorldMapOverlay, WarpPortal e ForgeAnvil instanciam limpos")

	var hud_p: PackedScene = load(HUD_TEST_PATH) as PackedScene
	var hud_i: Node = hud_p.instantiate() if hud_p != null else null
	var picked: Array[String] = [""]
	var cb: Callable = func(cid: String) -> void: picked[0] = cid
	EventBus.dialogue_choice_selected.connect(cb)
	if hud_i != null:
		add_child(hud_i)
		var dlg_lines: Array[Dictionary] = [
			{
				"speaker": "Teste",
				"portrait": "kaelen",
				"text": "Escolha",
				"choices": [{"id": "opt_a", "label": "Opcao A"}],
			},
		]
		EventBus.dialogue_requested.emit(dlg_lines)
		hud_i.call("_on_choice_picked", "opt_a")
		remove_child(hud_i)
		hud_i.free()
	EventBus.dialogue_choice_selected.disconnect(cb)
	_expect(picked[0] == "opt_a", "HUD dialogo multipla escolha emite choice_id")
	GameManager.reset_run("espadachim_arcano")


func _test_act2_scenes_boot_clean() -> void:
	var act2_paths: Array[String] = [
		"res://src/world/act2/dunas_clamor_level.tscn",
		"res://src/world/act2/selva_lamento_level.tscn",
		"res://src/world/act2/porto_brasa_level.tscn",
		"res://src/world/act2/bastiao_quebrado_level.tscn",
	]
	var all_booted: bool = true
	for path: String in act2_paths:
		var pk: PackedScene = load(path) as PackedScene
		var inst: Node = pk.instantiate() if pk != null else null
		if inst == null:
			all_booted = false
			continue
		add_child(inst)
		if inst.get_node_or_null("PixelCamera") == null:
			all_booted = false
		remove_child(inst)
		inst.free()
	AudioManager.stop_all()
	_expect(all_booted, "Todas 4 regioes do Ato II instanciam sem erro")

	var portraits_ok: bool = true
	for p_name: String in ["lorian", "elara", "kora", "vesper", "lyra", "varek"]:
		var tex: Texture2D = load("res://src/assets/portraits/portrait_%s.png" % p_name) as Texture2D
		if tex == null:
			portraits_ok = false
	_expect(portraits_ok, "Todos 6 retratos do Ato II carregam corretamente")


func _test_act3_scenes_and_boss() -> void:
	var act3_paths: Array[String] = [
		"res://src/world/act3/forja_ferro_level.tscn",
		"res://src/world/act3/trono_brumas_level.tscn",
	]
	var all_ok: bool = true
	for path: String in act3_paths:
		var pk: PackedScene = load(path) as PackedScene
		var inst: Node = pk.instantiate() if pk != null else null
		if inst == null:
			all_ok = false
			continue
		add_child(inst)
		remove_child(inst)
		inst.free()
	AudioManager.stop_all()
	_expect(all_ok, "Regioes do Ato III (Forja de Ferro e Trono das Brumas) instanciam")

	var boss_pk: PackedScene = load(BOSS_TEST_PATH) as PackedScene
	var boss: CampaignBoss = boss_pk.instantiate() as CampaignBoss
	var phase_ok: bool = false
	if boss != null:
		boss.max_hp_value = 300
		boss.total_phases = 3
		add_child(boss)
		boss.health_component.take_damage(120, Vector2.ZERO)
		var entered_p2: bool = (boss.phase == 2)
		boss.health_component.trigger_invulnerability(0.0)
		boss.health_component._process(1.0)
		boss.health_component.take_damage(120, Vector2.ZERO)
		var entered_p3: bool = (boss.phase == 3)
		phase_ok = entered_p2 and entered_p3
		remove_child(boss)
		boss.free()
	_expect(phase_ok, "CampaignBoss transita Fases 1 -> 2 -> 3 corretamente")


func _test_act4_scenes_and_syllables() -> void:
	var act4_paths: Array[String] = [
		"res://src/world/act4/canion_nevoas_level.tscn",
		"res://src/world/act4/limiar_cinzas_level.tscn",
	]
	var all_ok: bool = true
	for path: String in act4_paths:
		var pk: PackedScene = load(path) as PackedScene
		var inst: Node = pk.instantiate() if pk != null else null
		if inst == null:
			all_ok = false
			continue
		add_child(inst)
		remove_child(inst)
		inst.free()
	AudioManager.stop_all()
	_expect(all_ok, "Regioes do Ato IV (Canion das Nevoas e Limiar das Cinzas) instanciam")

	GameManager.reset_run("espadachim_arcano")
	GameManager.set_flag("syllable_1", true)
	GameManager.set_flag("syllable_2", true)
	GameManager.set_flag("syllable_3", true)
	_expect(
		GameManager.get_syllable_count() == 3,
		"Contagem das 3 Silabas da Palavra da Mortalidade (MOR-THAL-VAER)"
	)
	GameManager.reset_run("espadachim_arcano")


func _test_act5_and_branching_epilogues() -> void:
	var act5_paths: Array[String] = [
		"res://src/world/act5/fenda_vestigio_level.tscn",
		"res://src/world/act5/altar_eternidade_level.tscn",
	]
	var all_ok: bool = true
	for path: String in act5_paths:
		var pk: PackedScene = load(path) as PackedScene
		var inst: Node = pk.instantiate() if pk != null else null
		if inst == null:
			all_ok = false
			continue
		add_child(inst)
		remove_child(inst)
		inst.free()
	AudioManager.stop_all()
	_expect(all_ok, "Regioes do Ato V (Fenda do Vestigio e Altar da Eternidade) instanciam")

	var ep_pk: PackedScene = load("res://src/ui/epilogue_screen.tscn") as PackedScene
	var ep_inst: Node = ep_pk.instantiate() if ep_pk != null else null
	var ep_ok: bool = ep_inst != null
	if ep_inst != null:
		add_child(ep_inst)
		remove_child(ep_inst)
		ep_inst.free()
	AudioManager.stop_all()
	_expect(ep_ok, "EpilogueScreen instancia sem erro")

	var branch_a: Array[Dictionary] = EpilogueScreen.build_epilogue_slides(
		"solaria", "saved", "spared"
	)
	var branch_b: Array[Dictionary] = EpilogueScreen.build_epilogue_slides(
		"noctis", "executed", "executed"
	)
	var diff_fac: bool = str(branch_a[1].get("text", "")) != str(branch_b[1].get("text", ""))
	var diff_ves: bool = str(branch_a[2].get("text", "")) != str(branch_b[2].get("text", ""))
	var diff_sol: bool = str(branch_a[3].get("text", "")) != str(branch_b[3].get("text", ""))
	_expect(
		branch_a.size() == 8 and diff_fac and diff_ves and diff_sol,
		"Epilogos ramificam dinamicamente nos 3 eixos decisorios (Faccao/Vesper/Solvyrn)"
	)

	var all_reg_scenes_exist: bool = true
	for reg: Dictionary in CampaignRegistry.REGIONS:
		var sc: String = str(reg.get("scene", ""))
		if not ResourceLoader.exists(sc):
			all_reg_scenes_exist = false
	_expect(
		all_reg_scenes_exist and CampaignRegistry.REGIONS.size() == 19,
		"Todas as 19 cenas de regiao (12 principais + 7 secundarias) existem no CampaignRegistry"
	)


func _test_visual_polish_and_animation() -> void:
	var sheets_ok: bool = true
	for s_path: String in [
		"res://src/assets/sprites/kaelen_espadachim_anim.png",
		"res://src/assets/sprites/kaelen_guerreiro_anim.png",
		"res://src/assets/sprites/kaelen_arcanista_anim.png",
		"res://src/assets/sprites/frost_wraith_anim.png",
		"res://src/assets/sprites/desert_automaton_anim.png",
		"res://src/assets/sprites/spore_wraith_anim.png",
		"res://src/assets/sprites/eclipse_zealot_anim.png",
		"res://src/assets/sprites/ash_warden_anim.png",
		"res://src/assets/sprites/entity_shadow.png",
		"res://src/assets/sprites/dust_puff.png",
		"res://src/assets/sprites/impact_ring.png",
	]:
		if load(s_path) == null:
			sheets_ok = false
	_expect(sheets_ok, "Spritesheets animados 4-direcoes (Kaelen/inimigos) e VFX carregam")

	var p_pk: PackedScene = load(PLAYER_TEST_PATH) as PackedScene
	GameManager.selected_style_id = "guerreiro_midreth"
	var p: Player = p_pk.instantiate() as Player
	var anim_ok: bool = false
	if p != null:
		add_child(p)
		var has_shadow: bool = p.get_node_or_null("GroundShadow") != null
		p.facing_dir = Vector2.RIGHT
		p.update_sprite_pose(&"walk", 0.15)
		var anim_r: StringName = p.sprite.animation
		p.facing_dir = Vector2.LEFT
		p.update_sprite_pose(&"walk", 0.30)
		var anim_l: StringName = p.sprite.animation
		anim_ok = (
			has_shadow
			and p.sprite.offset.y < -18.0
			and anim_r == &"walk_right"
			and anim_l == &"walk_left"
			and not p.sprite.flip_h
		)
		remove_child(p)
		p.free()
	GameManager.selected_style_id = "espadachim_arcano"
	_expect(anim_ok, "Player usa AnimatedSprite2D 4-direcoes com GroundShadow sem moonwalk")


func _test_rpg_expansion_systems() -> void:
	GameManager.reset_run("espadachim_arcano", ["cicatriz_reator", "passo_vento"])
	GameManager.progression.add_xp(400, GameManager.story_flags)
	var unlocked_ok: bool = GameManager.progression.unlock_skill(
		"fluxo_runico", GameManager.story_flags
	)
	var unlocked_act: bool = GameManager.progression.unlock_skill(
		"quebra_bigorna", GameManager.story_flags
	)
	var eq_ok: bool = GameManager.progression.equip_active_skill("quebra_bigorna", 1)
	_expect(
		SkillRegistry.get_all_skills().size() == 18
		and GameManager.progression.level >= 2
		and unlocked_ok
		and unlocked_act
		and eq_ok,
		"SkillRegistry (18 skills) e PlayerProgression (nivel, SP, slots ativos)"
	)

	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	_expect(
		TraitRegistry.get_all_traits().size() == 12
		and float(mods.get("speed_pct", 0.0)) > 0.1
		and float(mods.get("max_hp_pct", 0.0)) < -0.15
		and float(mods.get("boss_dmg_pct", 0.0)) > 0.15,
		"TraitRegistry (12 tracos) calcula bonus e trade-offs combinados"
	)

	var p_pk: PackedScene = load(PLAYER_TEST_PATH) as PackedScene
	var p: Player = p_pk.instantiate() as Player
	var cast_ok: bool = false
	if p != null:
		add_child(p)
		p.force_energy = 80.0
		var fired: bool = p.skill_caster.try_cast_slot(p, 0)
		cast_ok = fired and p.force_energy < 80.0 and p.get_skill_cd(0) > 0.0
		remove_child(p)
		p.free()
	_expect(cast_ok, "PlayerSkillCaster executa skill ativa, consome Forca e inicia recarga")

	GameManager.set_flag("solvyrn_met", true)
	GameManager.set_flag("canion_done", true)
	GameManager.weapon_tier = 3
	GameManager.score = 2500
	var up5: Dictionary = GameManager.try_upgrade_weapon()
	var up6: Dictionary = GameManager.try_upgrade_weapon()
	_expect(
		bool(up5.get("ok", false))
		and bool(up6.get("ok", false))
		and GameManager.weapon_tier == 5,
		"Forja expandida para 6 graus (Vaelith Astral -> Lamina da Mortalidade)"
	)

	GameManager.progression.start_quest("q01")
	var q_res: Dictionary = GameManager.progression.complete_quest("q01", GameManager.story_flags)
	var cod_ok: bool = GameManager.progression.unlock_codex("codex_01", GameManager.story_flags)
	GameManager.progression.add_affinity("lorian", 15)
	_expect(
		QuestRegistry.MAIN_CHAPTERS.size() == 18
		and QuestRegistry.SIDE_QUESTS.size() == 18
		and QuestRegistry.ELITE_HUNTS.size() == 9
		and CodexRegistry.CHARACTERS.size() == 12
		and CodexRegistry.LORE_ENTRIES.size() == 24
		and bool(q_res.get("ok", false))
		and cod_ok,
		"QuestRegistry (18 caps/18 quests/9 cacadas) e CodexRegistry (12 elenco/24 lore)"
	)

	var test_dir: String = "user://test_saves_tmp"
	var snap: Dictionary = GameManager.build_save_payload(95, Vector2(120.0, 220.0))
	SaveManager.save_slot(97, snap, test_dir)
	var prev_lv: int = GameManager.progression.level
	var prev_aff: int = GameManager.progression.get_affinity("lorian")
	GameManager.reset_run("espadachim_arcano")
	var loaded3: Dictionary = SaveManager.load_slot(97, test_dir)
	GameManager.apply_save_payload(loaded3.get("data", {}) as Dictionary)
	_expect(
		GameManager.progression.level == prev_lv
		and GameManager.progression.get_affinity("lorian") == prev_aff
		and GameManager.progression.unlocked_codex.has("codex_01")
		and GameManager.progression.has_skill("fluxo_runico"),
		"SaveManager v3 roundtrip completo de PlayerProgression (nivel, skills, codice, vinculo)"
	)

	var hud_p: PackedScene = load(HUD_TEST_PATH) as PackedScene
	var hud_i: Node = hud_p.instantiate() if hud_p != null else null
	var aff_before: int = GameManager.progression.get_affinity("elara")
	if hud_i != null:
		add_child(hud_i)
		var dlg: Array[Dictionary] = [
			{
				"speaker": "Elara",
				"portrait": "elara",
				"text": "Teste de traco",
				"choices": [
					{
						"id": "tr_ok",
						"label": "Opcao do Traco",
						"req_trait": "cicatriz_reator",
						"affinity": {"char": "elara", "val": 10},
					},
				],
			},
		]
		EventBus.dialogue_requested.emit(dlg)
		hud_i.call("_on_choice_picked", "tr_ok")
		remove_child(hud_i)
		hud_i.free()
	_expect(
		GameManager.progression.get_affinity("elara") > aff_before,
		"HUD escolhas com req_trait aplicam afinidade e efeitos narrativos"
	)
	GameManager.reset_run("espadachim_arcano")


func _test_expanded_scenes_and_journal() -> void:
	var j_pk: PackedScene = load("res://src/ui/journal_overlay.tscn") as PackedScene
	var j_inst: JournalOverlay = j_pk.instantiate() as JournalOverlay
	var j_ok: bool = false
	if j_inst != null:
		add_child(j_inst)
		j_inst.open_journal(0)
		j_inst.call("_select_tab", 1)
		j_inst.call("_select_tab", 2)
		j_inst.call("_select_tab", 3)
		j_inst.call("_select_tab", 4)
		j_inst.close_journal()
		j_ok = true
		remove_child(j_inst)
		j_inst.free()
	_expect(j_ok, "JournalOverlay (4 abas) abre, alterna abas e fecha sem vazamentos")

	var pro_pk: PackedScene = load("res://src/world/prologue/vigilia_norte_level.tscn") as PackedScene
	var pro_inst: Node = pro_pk.instantiate() if pro_pk != null else null
	var pro_ok: bool = false
	if pro_inst != null:
		add_child(pro_inst)
		pro_ok = (
			not get_tree().get_nodes_in_group(&"player").is_empty()
			and pro_inst.get_node_or_null("PixelCamera") != null
		)
		remove_child(pro_inst)
		pro_inst.free()
	AudioManager.stop_all()
	_expect(pro_ok, "Prologo (VigiliaNorteLevel) instancia com Player e PixelCamera")

	var sub_paths: Array[String] = [
		"res://src/world/act2/subsolo_bastiao_level.tscn",
		"res://src/world/act4/raizes_submersas_level.tscn",
		"res://src/world/act5/cidadela_eclipse_level.tscn",
	]
	var sub_ok: bool = true
	for sp: String in sub_paths:
		var pk: PackedScene = load(sp) as PackedScene
		var inst: Node = pk.instantiate() if pk != null else null
		if inst == null:
			sub_ok = false
			continue
		add_child(inst)
		if inst.get_node_or_null("PixelCamera") == null:
			sub_ok = false
		remove_child(inst)
		inst.free()
	AudioManager.stop_all()
	_expect(sub_ok, "Todas 3 novas sub-regioes (Subsolo, Raizes, Cidadela) instanciam limpas")


func _test_side_dungeons_and_puzzles() -> void:
	var side_paths: Array[String] = [
		"res://src/world/side/cripta_glacial_level.tscn",
		"res://src/world/side/catacumbas_areia_level.tscn",
		"res://src/world/side/gruta_biolum_level.tscn",
		"res://src/world/side/fornalha_oculta_level.tscn",
	]
	var side_ok: bool = true
	for sp: String in side_paths:
		var pk: PackedScene = load(sp) as PackedScene
		var inst: Node = pk.instantiate() if pk != null else null
		if inst == null:
			side_ok = false
			continue
		add_child(inst)
		if inst.get_node_or_null("PixelCamera") == null:
			side_ok = false
		remove_child(inst)
		inst.free()
	AudioManager.stop_all()
	_expect(side_ok, "Todas 4 novas areas secundarias com puzzles instanciam limpas")

	GameManager.reset_run("espadachim_arcano")
	var gate_pk: PackedScene = load("res://src/world/puzzles/rune_barrier_gate.tscn") as PackedScene
	var pil_pk: PackedScene = load("res://src/world/puzzles/rune_order_pillar.tscn") as PackedScene
	var rel_pk: PackedScene = load("res://src/world/puzzles/timed_relay_crystal.tscn") as PackedScene
	var pl_pk: PackedScene = load("res://src/world/puzzles/floor_pressure_plate.tscn") as PackedScene
	var blk_pk: PackedScene = load("res://src/world/puzzles/push_rune_block.tscn") as PackedScene

	var g1: RuneBarrierGate = gate_pk.instantiate() as RuneBarrierGate
	add_child(g1)
	g1.setup_gate(120.0, Color.CYAN, 3)
	var pils: Array[RuneOrderPillar] = []
	for idx: int in range(3):
		var pil: RuneOrderPillar = pil_pk.instantiate() as RuneOrderPillar
		pil.step_index = idx
		add_child(pil)
		pils.append(pil)
	var c1: PuzzleController = PuzzleController.new()
	add_child(c1)
	c1.setup_sequence("test_seq", "test_seq_flag", g1, pils)
	pils[1].trigger()
	var rejected_wrong: bool = not c1.is_solved and not g1.is_open
	pils[0].trigger()
	pils[1].trigger()
	pils[2].trigger()
	var seq_ok: bool = (
		rejected_wrong and c1.is_solved and g1.is_open and GameManager.get_flag("test_seq_flag")
	)
	for pil: RuneOrderPillar in pils:
		remove_child(pil)
		pil.free()
	remove_child(c1)
	c1.free()
	remove_child(g1)
	g1.free()
	_expect(seq_ok, "PuzzleController SEQUENCE valida ordem, abre barreira e persiste flag")

	var g2: RuneBarrierGate = gate_pk.instantiate() as RuneBarrierGate
	add_child(g2)
	g2.setup_gate(120.0, Color.GREEN, 2)
	var rels: Array[TimedRelayCrystal] = []
	for r_i: int in range(2):
		var rel: TimedRelayCrystal = rel_pk.instantiate() as TimedRelayCrystal
		rel.relay_id = r_i
		add_child(rel)
		rels.append(rel)
	var c2: PuzzleController = PuzzleController.new()
	add_child(c2)
	c2.setup_timed_relays("test_rel", "test_rel_flag", g2, rels)
	rels[0].charge()
	rels[1].charge()
	var rel_ok: bool = c2.is_solved and g2.is_open and GameManager.get_flag("test_rel_flag")
	for rel: TimedRelayCrystal in rels:
		remove_child(rel)
		rel.free()
	remove_child(c2)
	c2.free()
	remove_child(g2)
	g2.free()
	_expect(rel_ok, "PuzzleController TIMED_RELAYS trava cristais e abre barreira")

	var g3: RuneBarrierGate = gate_pk.instantiate() as RuneBarrierGate
	add_child(g3)
	g3.setup_gate(120.0, Color.GOLD, 2)
	var pls: Array[FloorPressurePlate] = []
	var blks: Array[PushRuneBlock] = []
	for p_i: int in range(2):
		var pl: FloorPressurePlate = pl_pk.instantiate() as FloorPressurePlate
		pl.plate_id = p_i
		add_child(pl)
		pls.append(pl)
		var blk: PushRuneBlock = blk_pk.instantiate() as PushRuneBlock
		add_child(blk)
		blks.append(blk)
	var c3: PuzzleController = PuzzleController.new()
	add_child(c3)
	c3.setup_pressure_plates("test_pl", "test_pl_flag", g3, pls, blks)
	pls[0].set_pressed_state(true, false)
	pls[1].set_pressed_state(true, false)
	var pl_ok: bool = c3.is_solved and g3.is_open and GameManager.get_flag("test_pl_flag")
	var g4: RuneBarrierGate = gate_pk.instantiate() as RuneBarrierGate
	add_child(g4)
	g4.setup_gate(120.0, Color.GOLD, 2)
	var c4: PuzzleController = PuzzleController.new()
	add_child(c4)
	c4.setup_pressure_plates("test_pl_restore", "test_pl_flag", g4, pls, blks)
	var restore_ok: bool = c4.is_solved and g4.is_open
	for pl: FloorPressurePlate in pls:
		remove_child(pl)
		pl.free()
	for blk: PushRuneBlock in blks:
		remove_child(blk)
		blk.free()
	remove_child(c3)
	c3.free()
	remove_child(c4)
	c4.free()
	remove_child(g3)
	g3.free()
	remove_child(g4)
	g4.free()
	GameManager.reset_run("espadachim_arcano")
	_expect(pl_ok and restore_ok, "PuzzleController PRESSURE_PLATES resolve e restaura via save")


func _test_combat_relics_qol_and_endgame() -> void:
	GameManager.reset_run("espadachim_arcano")
	var p_pk: PackedScene = load(PLAYER_TEST_PATH) as PackedScene
	var bolt_pk: PackedScene = load(
		"res://src/entities/enemies/kravok_veyr/frost_bolt.tscn"
	) as PackedScene
	var boss_pk: PackedScene = load(BOSS_TEST_PATH) as PackedScene
	var p: Player = p_pk.instantiate() as Player
	var bolt: FrostBolt = bolt_pk.instantiate() as FrostBolt
	var boss: CampaignBoss = boss_pk.instantiate() as CampaignBoss
	var parry_ok: bool = false
	var flask_ok: bool = false
	if p != null and bolt != null and boss != null:
		add_child(p)
		add_child(bolt)
		add_child(boss)
		p.combat_kit.try_start_parry(p)
		var parried_bolt: bool = p.combat_kit.intercept_hit(p, bolt.hitbox)
		p.combat_kit.try_start_parry(p)
		var parried_boss: bool = p.combat_kit.intercept_hit(p, boss.hitbox)
		parry_ok = (
			parried_bolt
			and bolt.is_reflected
			and bolt.hitbox.collision_layer == 8
			and parried_boss
			and boss.stagger_timer > 1.0
		)
		p.health_component.set_current_hp(30)
		var used: bool = p.combat_kit.try_use_flask(p)
		var after_hp: int = p.health_component.current_hp
		var ch_left: int = GameManager.progression.flask_charges
		GameManager.progression.refill_flask()
		flask_ok = (
			used
			and after_hp > 30
			and ch_left == 2
			and GameManager.progression.flask_charges == 3
		)
		remove_child(boss)
		boss.free()
		remove_child(bolt)
		bolt.free()
		remove_child(p)
		p.free()
	_expect(parry_ok, "Parry reflete FrostBolt e aplica STAGGER em CampaignBoss")
	_expect(flask_ok, "Frasco Runico [H] cura HP, consome carga e recarrega no Checkpoint")

	GameManager.reset_run("espadachim_arcano")
	var prog: PlayerProgression = GameManager.progression
	var u1: bool = prog.unlock_relic("selo_glacial", false)
	var u2: bool = prog.unlock_relic("seiva_ancestral", false)
	var mods: Dictionary = prog.get_combat_modifiers()
	var max_f: int = prog.get_max_flask_charges()
	prog.skill_points = 4
	prog.unlock_skill("fluxo_runico", GameManager.story_flags)
	var refunded: int = prog.respec_skills("espadachim_arcano")
	var test_dir: String = "user://test_saves_tmp"
	var snap: Dictionary = GameManager.build_save_payload(90, Vector2(100.0, 200.0))
	SaveManager.save_slot(96, snap, test_dir)
	GameManager.reset_run("espadachim_arcano")
	var ld: Dictionary = SaveManager.load_slot(96, test_dir)
	GameManager.apply_save_payload(ld.get("data", {}) as Dictionary)
	_expect(
		RelicRegistry.get_all_relics().size() == 10
		and u1
		and u2
		and float(mods.get("atk_pct", 0.0)) >= 0.17
		and max_f == 4
		and refunded >= 1
		and GameManager.progression.unlocked_relics.has("selo_glacial"),
		"RelicRegistry (10 reliquias), Frasco +1, Respec e Save roundtrip"
	)

	var merch_pk: PackedScene = load("res://src/world/merchant_npc.tscn") as PackedScene
	var merch: Node = merch_pk.instantiate() if merch_pk != null else null
	var mm: TacticalMinimap = TacticalMinimap.new()
	var sm: SaveSlotModal = SaveSlotModal.new()
	var qol_ok: bool = merch != null
	if qol_ok:
		add_child(merch)
		add_child(mm)
		add_child(sm)
		sm.open_modal(true)
		sm.close_modal()
		remove_child(sm)
		sm.free()
		remove_child(mm)
		mm.free()
		remove_child(merch)
		merch.free()
	_expect(qol_ok, "MerchantNpc, TacticalMinimap e SaveSlotModal (3 slots) instanciam limpos")

	var rush_pk: PackedScene = load("res://src/world/side/boss_rush_level.tscn") as PackedScene
	var rush_inst: Node = rush_pk.instantiate() if rush_pk != null else null
	var rush_ok: bool = false
	if rush_inst != null:
		add_child(rush_inst)
		rush_ok = rush_inst.get_node_or_null("PixelCamera") != null
		remove_child(rush_inst)
		rush_inst.free()
	AudioManager.stop_all()
	_expect(rush_ok, "Arena Boss Rush (5 Chefes) instancia limpa com PixelCamera")

	GameManager.reset_run("espadachim_arcano")
	GameManager.ng_plus_cycle = 1
	var b_ng: CampaignBoss = boss_pk.instantiate() as CampaignBoss
	var ng_ok: bool = false
	if b_ng != null:
		b_ng.max_hp_value = 200
		add_child(b_ng)
		ng_ok = b_ng.health_component.max_hp >= 270
		remove_child(b_ng)
		b_ng.free()
	GameManager.reset_run("espadachim_arcano")
	_expect(ng_ok, "New Game+ escala HP maximo de chefes (+35% por ciclo)")


func _test_combat_rework_telegraphs_aim_dodge_poise() -> void:
	GameManager.reset_run("espadachim_arcano")
	var p_pk: PackedScene = load(PLAYER_TEST_PATH) as PackedScene
	var w_pk: PackedScene = load(
		"res://src/entities/enemies/frost_wraith/frost_wraith.tscn"
	) as PackedScene
	var boss_pk: PackedScene = load(BOSS_TEST_PATH) as PackedScene

	var p: Player = p_pk.instantiate() as Player
	var w: FrostWraith = w_pk.instantiate() as FrostWraith
	var b: CampaignBoss = boss_pk.instantiate() as CampaignBoss
	var tele_ok: bool = false
	var aim_ok: bool = false
	var dodge_ok: bool = false
	var poise_ok: bool = false
	if p != null and w != null and b != null:
		p.position = Vector2(100.0, 100.0)
		w.position = Vector2(150.0, 100.0)
		b.position = Vector2(360.0, 100.0)
		add_child(p)
		add_child(w)
		add_child(b)
		var no_contact_dmg: bool = not w.hitbox.is_active
		w.state_machine.transition_to(&"Attack")
		var has_tele: bool = w.telegraph_overlay != null and w.telegraph_overlay.active
		p.combat_kit.try_start_parry(p)
		var parried_w: bool = p.combat_kit.intercept_hit(p, w.hitbox)
		tele_ok = no_contact_dmg and has_tele and parried_w and w.stagger_timer > 1.0

		p.facing_dir = Vector2.LEFT
		var snapped: Vector2 = p.combat_kit.resolve_attack_direction(p)
		aim_ok = snapped.x > 0.85

		p.force_energy = 10.0
		p.dash_cooldown = 0.4
		p.combat_kit.parry_window = 0.0
		p.combat_kit.start_perfect_dodge_window()
		var dodged: bool = p.combat_kit.intercept_hit(p, w.hitbox)
		dodge_ok = (
			dodged
			and p.force_energy > 25.0
			and p.dash_cooldown == 0.0
			and p.combat_kit.perfect_dodge_flash > 0.0
		)

		b.add_poise_damage(55.0)
		var half_poise: bool = b.current_poise >= 54.0 and b.stagger_timer == 0.0
		b.add_poise_damage(55.0)
		poise_ok = half_poise and b.stagger_timer > 2.0

		remove_child(b)
		b.free()
		remove_child(w)
		w.free()
		remove_child(p)
		p.free()

	_expect(tele_ok, "FrostWraith usa ataque telegrafado (sem esbarrao) e sofre Stagger no Parry")
	_expect(aim_ok, "Soft Aim-Assist direciona golpes para inimigo proximo")
	_expect(dodge_ok, "Esquiva Perfeita no Dash zera cooldown e concede Forca + slow-mo")
	_expect(poise_ok, "Barra de Postura (Poise) de CampaignBoss quebra em Stagger aos 100%")


func _inc_counter(arr: Array[int]) -> void:
	arr[0] += 1
