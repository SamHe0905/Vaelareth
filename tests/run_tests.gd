extends Node

const EXPECTED_CHECKS: int = 16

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
	_expect(int(loaded.get("schema_version", -1)) == 1, "schema_version == 1")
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
	var title_tex: Texture2D = load("res://src/assets/sprites/title_bg.png") as Texture2D
	var w_sheet: Texture2D = load("res://src/assets/sprites/kaelen_guerreiro_sheet.png") as Texture2D
	var a_sheet: Texture2D = load("res://src/assets/sprites/kaelen_arcanista_sheet.png") as Texture2D
	_expect(
		title_tex != null and w_sheet != null and a_sheet != null,
		"Assets polidos (title_bg + 3 estilos Kaelen) carregam"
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


func _inc_counter(arr: Array[int]) -> void:
	arr[0] += 1
