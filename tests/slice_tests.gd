class_name SliceTests
extends RefCounted

const PLAYER_PATH: String = "res://src/entities/player/player.tscn"


static func run_phase1(host: Node, expect_cb: Callable) -> void:
	var p_pk: PackedScene = load(PLAYER_PATH) as PackedScene

	# 1) Egide evita golpe letal e emite valor final ja reduzido
	GameManager.reset_run("espadachim_arcano", ["cicatriz_reator", "passo_vento"])
	var p1: Player = p_pk.instantiate() as Player
	var aegis_ok: bool = false
	if p1 != null:
		host.add_child(p1)
		p1.health_component.set_current_hp(20)
		p1.activate_aegis_shield(3.0)
		var dmg_seen: Array[int] = [0]
		var cb1: Callable = func(amt: int, _kb: Vector2) -> void: dmg_seen[0] = amt
		p1.health_component.damaged.connect(cb1)
		p1.health_component.take_damage(30, Vector2.ZERO)
		aegis_ok = (
			not p1.health_component.is_dead
			and p1.health_component.current_hp > 0
			and dmg_seen[0] < 20
		)
		host.remove_child(p1)
		p1.free()
	expect_cb.call(aegis_ok, "Fase 1: Egide reduz dano antes da subtracao e salva de golpe letal")

	# 2) Dano extra (+18% pacto_abissal) pode matar um golpe que sem bonus nao mataria
	GameManager.reset_run("espadachim_arcano", ["pacto_abissal", "passo_vento"])
	var p2: Player = p_pk.instantiate() as Player
	var extra_kills_ok: bool = false
	if p2 != null:
		host.add_child(p2)
		p2.health_component.set_current_hp(22)
		var dmg_seen2: Array[int] = [0]
		var cb2: Callable = func(amt: int, _kb: Vector2) -> void: dmg_seen2[0] = amt
		p2.health_component.damaged.connect(cb2)
		p2.health_component.take_damage(20, Vector2.ZERO)
		extra_kills_ok = (
			p2.health_component.is_dead
			and p2.health_component.current_hp == 0
			and dmg_seen2[0] >= 23
		)
		host.remove_child(p2)
		p2.free()
	expect_cb.call(
		extra_kills_ok, "Fase 1: Dano extra (dmg_taken_pct) aplicado antes mata normalmente"
	)

	# 3) Lamina Encantada nao e gasta por get_attack_damage/compute_skill_damage/bolt; so no acerto
	GameManager.reset_run("arcanista_forca", ["cicatriz_reator", "passo_vento"])
	var p3: Player = p_pk.instantiate() as Player
	var dummy_area: Area2D = Area2D.new()
	var enchant_ok: bool = false
	if p3 != null:
		host.add_child(p3)
		host.add_child(dummy_area)
		var base_no_buff: int = p3.get_attack_damage(0)
		p3.grant_enchanted_blade()
		var boosted_1: int = p3.get_attack_damage(0)
		var boosted_2: int = p3.get_attack_damage(0)
		var sk_dmg: int = p3.compute_skill_damage(1.5)
		p3.perform_slash_vfx(0)
		var kept_before_hit: bool = (
			p3.has_enchanted_blade()
			and boosted_1 > base_no_buff
			and boosted_1 == boosted_2
			and sk_dmg > 0
		)
		p3.hitbox.hit_confirmed.emit(dummy_area)
		var consumed_on_hit: bool = not p3.has_enchanted_blade()
		enchant_ok = kept_before_hit and consumed_on_hit
		host.remove_child(dummy_area)
		dummy_area.free()
		host.remove_child(p3)
		p3.free()
	GameManager.reset_run("espadachim_arcano")
	expect_cb.call(
		enchant_ok, "Fase 1: Lamina Encantada e pura no calculo e so consome no acerto real"
	)


static func run_phase2(host: Node, expect_cb: Callable) -> void:
	var p_pk: PackedScene = load(PLAYER_PATH) as PackedScene
	var styles_ok: bool = true
	for sid: String in ["espadachim_arcano", "guerreiro_midreth", "arcanista_forca"]:
		GameManager.selected_style_id = sid
		var p: Player = p_pk.instantiate() as Player
		if p == null:
			styles_ok = false
			continue
		host.add_child(p)
		var sf: SpriteFrames = p.sprite.sprite_frames
		if sf == null:
			styles_ok = false
		else:
			for dir_k: String in ["down", "up", "right", "left"]:
				var idle_n: StringName = StringName("idle_" + dir_k)
				var walk_n: StringName = StringName("walk_" + dir_k)
				var atk1_n: StringName = StringName("attack1_" + dir_k)
				var atk3_n: StringName = StringName("attack3_" + dir_k)
				var dash_n: StringName = StringName("dash_" + dir_k)
				var hurt_n: StringName = StringName("hurt_" + dir_k)
				var dead_n: StringName = StringName("dead_" + dir_k)
				if (
					not sf.has_animation(idle_n)
					or sf.get_frame_count(idle_n) < 3
					or not sf.has_animation(walk_n)
					or sf.get_frame_count(walk_n) < 4
					or not sf.has_animation(atk1_n)
					or sf.get_frame_count(atk1_n) < 3
					or not sf.has_animation(atk3_n)
					or sf.get_frame_count(atk3_n) < 3
					or not sf.has_animation(dash_n)
					or sf.get_frame_count(dash_n) < 2
					or not sf.has_animation(hurt_n)
					or sf.get_frame_count(hurt_n) < 2
					or not sf.has_animation(dead_n)
					or sf.get_frame_count(dead_n) < 3
				):
					styles_ok = false
		host.remove_child(p)
		p.free()
	GameManager.selected_style_id = "espadachim_arcano"
	expect_cb.call(
		styles_ok, "Fase 2: 3 estilos possuem SpriteFrames 4-dir com quadros reais por estado"
	)

	var p_fsm: Player = p_pk.instantiate() as Player
	var fsm_anim_ok: bool = false
	if p_fsm != null:
		host.add_child(p_fsm)
		p_fsm.facing_dir = Vector2.RIGHT
		p_fsm.state_machine.transition_to(&"Move")
		var a_move: StringName = p_fsm.sprite.animation
		p_fsm.combo_step = 0
		p_fsm.state_machine.transition_to(&"Attack")
		var a_atk1: StringName = p_fsm.sprite.animation
		p_fsm.facing_dir = Vector2.LEFT
		p_fsm.state_machine.transition_to(&"Dash")
		var a_dash: StringName = p_fsm.sprite.animation
		p_fsm.facing_dir = Vector2.UP
		p_fsm.state_machine.transition_to(&"Idle")
		var a_idle: StringName = p_fsm.sprite.animation
		p_fsm.facing_dir = Vector2.DOWN
		p_fsm.state_machine.transition_to(&"Hurt")
		var a_hurt: StringName = p_fsm.sprite.animation
		p_fsm.state_machine.transition_to(&"Dead")
		var a_dead: StringName = p_fsm.sprite.animation
		fsm_anim_ok = (
			a_idle == &"idle_up"
			and a_move == &"walk_right"
			and a_atk1 == &"attack1_right"
			and a_dash == &"dash_left"
			and a_hurt == &"hurt_down"
			and a_dead == &"dead_down"
		)
		host.remove_child(p_fsm)
		p_fsm.free()
	expect_cb.call(
		fsm_anim_ok, "Fase 2: StateMachine do Player aciona animacoes reais por estado e direcao"
	)


static func run_phase3(host: Node, expect_cb: Callable) -> void:
	var pro_pk: PackedScene = load("res://src/world/prologue/vigilia_norte_level.tscn") as PackedScene
	var pro_inst: Node = pro_pk.instantiate() if pro_pk != null else null
	var tilemap_ok: bool = false
	if pro_inst != null:
		host.add_child(pro_inst)
		var g_layer: TileMapLayer = pro_inst.get_node_or_null("GroundLayer") as TileMapLayer
		var w_layer: TileMapLayer = pro_inst.get_node_or_null("WallsLayer") as TileMapLayer
		var d_layer: TileMapLayer = pro_inst.get_node_or_null("DecorLayer") as TileMapLayer
		var ws: Vector2 = pro_inst.call(&"get_world_bounds_size") as Vector2
		tilemap_ok = (
			g_layer != null
			and w_layer != null
			and d_layer != null
			and w_layer.tile_set != null
			and w_layer.tile_set.get_physics_layers_count() >= 1
			and ws.x >= 1152.0
			and ws.y >= 768.0
		)
		host.remove_child(pro_inst)
		pro_inst.free()
	AudioManager.stop_all()
	expect_cb.call(
		tilemap_ok, "Fase 3: Prologo usa TileMapLayer 16x16 com colisao nativa em mapa 1152x768"
	)

	var gr_pk: PackedScene = load("res://src/world/geada_rubra_level.tscn") as PackedScene
	var gr_inst: Node = gr_pk.instantiate() if gr_pk != null else null
	var poly_ok: bool = false
	if gr_inst != null:
		host.add_child(gr_inst)
		var col_body: Node = gr_inst.get_node_or_null("WorldCollisions")
		var poly_cnt: int = 0
		if col_body != null:
			for ch: Node in col_body.get_children():
				if ch is CollisionPolygon2D:
					poly_cnt += 1
		var players: Array[Node] = host.get_tree().get_nodes_in_group(&"player")
		var scaled_ok: bool = (
			not players.is_empty() and (players[0] as Node2D).scale.x < 0.95
		)
		poly_ok = poly_cnt >= 10 and scaled_ok
		host.remove_child(gr_inst)
		gr_inst.free()
	AudioManager.stop_all()
	expect_cb.call(
		poly_ok, "Fase 3: Geada Rubra usa CollisionPolygon2D fieis e escala coerente com casas"
	)


static func run_phase4(host: Node, expect_cb: Callable) -> void:
	var prev_state: GameManager.GameState = GameManager.current_state
	GameManager.current_state = GameManager.GameState.PLAYING
	var p_pk: PackedScene = load(PLAYER_PATH) as PackedScene
	var pl: Player = p_pk.instantiate() as Player
	pl.add_to_group(&"player")
	pl.global_position = Vector2(200.0, 200.0)
	host.add_child(pl)

	# 1) GlacialStalker: Patrol -> Rush -> Slash (telegraph + lunge) + Parry Stagger
	var st_pk: PackedScene = (
		load("res://src/entities/enemies/act1/glacial_stalker.tscn") as PackedScene
	)
	var stalker: GlacialStalker = st_pk.instantiate() as GlacialStalker
	stalker.global_position = Vector2(232.0, 200.0)
	host.add_child(stalker)
	stalker.state_machine.current_state.physics_update(0.05)
	var rushed: bool = stalker.state_machine.current_state.name == "Rush"
	stalker.state_machine.current_state.physics_update(0.30)
	stalker.state_machine.current_state.physics_update(0.05)
	var slashed: bool = stalker.state_machine.current_state.name == "Slash"
	stalker.state_machine.current_state.physics_update(0.15)
	var tele_on: bool = stalker.telegraph_overlay != null and stalker.telegraph_overlay.active
	pl.combat_kit.try_start_parry(pl)
	var parried: bool = pl.combat_kit.intercept_hit(pl, stalker.hitbox)
	var stalker_ok: bool = rushed and slashed and tele_on and parried and stalker.stagger_timer > 1.0
	host.remove_child(stalker)
	stalker.free()
	expect_cb.call(
		stalker_ok, "Fase 4: GlacialStalker avanca, telegrafa corte e sofre Stagger no Parry"
	)

	# 2) RimeArcher: recua (Retreat) de perto e mira/dispara (AimShoot) em media distancia
	var ar_pk: PackedScene = load("res://src/entities/enemies/act1/rime_archer.tscn") as PackedScene
	var archer: RimeArcher = ar_pk.instantiate() as RimeArcher
	archer.global_position = Vector2(250.0, 200.0)
	host.add_child(archer)
	archer.state_machine.current_state.physics_update(0.05)
	archer.state_machine.current_state.physics_update(0.05)
	var retreated: bool = archer.state_machine.current_state.name == "Retreat"
	archer.global_position = Vector2(335.0, 200.0)
	archer.state_machine.transition_to(&"Kite")
	archer.state_machine.current_state.physics_update(0.50)
	archer.state_machine.current_state.physics_update(0.05)
	var aimed: bool = archer.state_machine.current_state.name == "AimShoot"
	var archer_ok: bool = retreated and aimed
	host.remove_child(archer)
	archer.free()
	expect_cb.call(
		archer_ok, "Fase 4: RimeArcher foge quando jogador aproxima e dispara em media distancia"
	)

	# 3) FrostGolem: Slam AoE -> PunishWindow com is_punishable e +40% dano recebido
	var go_pk: PackedScene = load("res://src/entities/enemies/act1/frost_golem.tscn") as PackedScene
	var golem: FrostGolem = go_pk.instantiate() as FrostGolem
	golem.global_position = Vector2(236.0, 200.0)
	host.add_child(golem)
	golem.state_machine.transition_to(&"Slam")
	golem.state_machine.current_state.physics_update(0.30)
	var golem_aoe: bool = (
		golem.telegraph_overlay != null
		and golem.telegraph_overlay.active
		and golem.telegraph_overlay.is_aoe
	)
	golem.state_machine.current_state.physics_update(0.40)
	var in_punish: bool = (
		golem.state_machine.current_state.name == "PunishWindow" and golem.is_punishable
	)
	var hp_before: int = golem.health_component.current_hp
	golem.health_component.take_damage(20, Vector2.ZERO)
	var taken: int = hp_before - golem.health_component.current_hp
	var golem_ok: bool = golem_aoe and in_punish and taken >= 27
	host.remove_child(golem)
	golem.free()
	expect_cb.call(
		golem_ok, "Fase 4: FrostGolem telegrafa golpe AoE e abre janela de punicao (+40% dano)"
	)

	# 4) RuneChanter: entra em ChantBuff e fortalece aliado proximo (buff_timer > 0)
	var ch_pk: PackedScene = load("res://src/entities/enemies/act1/rune_chanter.tscn") as PackedScene
	var chanter: RuneChanter = ch_pk.instantiate() as RuneChanter
	var ally: GlacialStalker = st_pk.instantiate() as GlacialStalker
	chanter.global_position = Vector2(325.0, 200.0)
	ally.global_position = Vector2(290.0, 200.0)
	host.add_child(ally)
	host.add_child(chanter)
	chanter.state_machine.current_state.physics_update(0.70)
	chanter.state_machine.current_state.physics_update(0.05)
	var chanting: bool = chanter.state_machine.current_state.name == "ChantBuff"
	chanter.state_machine.current_state.physics_update(0.60)
	var chanter_ok: bool = chanting and ally.buff_timer > 4.0
	host.remove_child(chanter)
	chanter.free()
	host.remove_child(ally)
	ally.free()
	host.remove_child(pl)
	pl.free()
	GameManager.current_state = prev_state
	AudioManager.stop_all()
	expect_cb.call(
		chanter_ok, "Fase 4: RuneChanter canaliza ChantBuff e fortalece aliados proximos"
	)


static func run_phase5(host: Node, expect_cb: Callable) -> void:
	var prev_state: GameManager.GameState = GameManager.current_state
	GameManager.current_state = GameManager.GameState.PLAYING
	var kv_pk: PackedScene = (
		load("res://src/entities/enemies/kravok_veyr/kravok_veyr.tscn") as PackedScene
	)
	var kv: KravokVeyr = kv_pk.instantiate() as KravokVeyr
	var cycle_ok: bool = false
	var poise_ok: bool = false
	if kv != null:
		kv.global_position = Vector2(384.0, 140.0)
		host.add_child(kv)
		var idle_safe: bool = not kv.hitbox.is_active
		kv.start_swoop_telegraph()
		kv._physics_process(0.25)
		var tele_ok: bool = (
			kv.boss_state == KravokVeyr.BossState.SWOOP_WINDUP
			and kv.telegraph_overlay != null
			and kv.telegraph_overlay.active
			and not kv.hitbox.is_active
		)
		kv._physics_process(0.40)
		var dive_active: bool = (
			kv.boss_state == KravokVeyr.BossState.SWOOP_DIVE and kv.hitbox.is_active
		)
		kv._physics_process(0.70)
		var punish_ok: bool = (
			kv.boss_state == KravokVeyr.BossState.PUNISH_LANDED
			and kv.is_punishable
			and not kv.hitbox.is_active
		)
		var hp_p: int = kv.health_component.current_hp
		kv.health_component.take_damage(20, Vector2.ZERO)
		var punish_bonus: bool = (hp_p - kv.health_component.current_hp) >= 25
		cycle_ok = idle_safe and tele_ok and dive_active and punish_ok and punish_bonus

		var staggered_emitted: Array[bool] = [false]
		var cb_st: Callable = func(_n: String, _d: float) -> void: staggered_emitted[0] = true
		EventBus.boss_staggered.connect(cb_st)
		kv.add_poise_damage(100.0)
		EventBus.boss_staggered.disconnect(cb_st)
		var in_stag: bool = (
			kv.boss_state == KravokVeyr.BossState.STAGGERED
			and kv.stagger_timer > 2.0
			and staggered_emitted[0]
		)
		kv.health_component._process(1.0)
		var hp_s: int = kv.health_component.current_hp
		kv.health_component.take_damage(20, Vector2.ZERO)
		var stag_bonus: bool = (hp_s - kv.health_component.current_hp) >= 30
		poise_ok = in_stag and stag_bonus
		host.remove_child(kv)
		kv.free()
	GameManager.current_state = prev_state
	AudioManager.stop_all()
	expect_cb.call(
		cycle_ok,
		"Fase 5: Kravok-Veyr telegrafa mergulho, ativa hitbox so no bote e abre janela de punicao"
	)
	expect_cb.call(
		poise_ok, "Fase 5: Kravok-Veyr possui barra de Poise com Stagger e +50% dano recebido"
	)


static func run_phase6(host: Node, expect_cb: Callable) -> void:
	# 1) DemoEndScreen instancia limpa e formata tempo de jogo + resumo da demo
	GameManager.reset_run("espadachim_arcano")
	GameManager.progression.playtime_sec = 125.0
	GameManager.dragon_repelled = true
	var end_pk: PackedScene = load(GameManager.DEMO_END_SCENE) as PackedScene
	var end_sc: DemoEndScreen = end_pk.instantiate() as DemoEndScreen if end_pk != null else null
	var end_ok: bool = false
	if end_sc != null:
		host.add_child(end_sc)
		end_ok = (
			DemoEndScreen.format_playtime(125.0) == "02:05"
			and DemoEndScreen.format_playtime(3665.0) == "01:01:05"
			and end_sc.summary_label != null
			and end_sc.summary_label.text.contains("02:05")
			and end_sc.summary_label.text.contains("Kravok-Veyr")
		)
		host.remove_child(end_sc)
		end_sc.free()
	AudioManager.stop_all()
	expect_cb.call(
		end_ok, "Fase 6: DemoEndScreen exibe tempo de jogo formatado e resumo da demo"
	)

	# 2) VERTICAL_SLICE_MODE oculta Atos II-V no WorldMapOverlay e oculta Boss Rush no Menu
	var wm_pk: PackedScene = load("res://src/ui/world_map_overlay.tscn") as PackedScene
	var wm: WorldMapOverlay = wm_pk.instantiate() as WorldMapOverlay if wm_pk != null else null
	var mm_pk: PackedScene = load("res://src/ui/main_menu.tscn") as PackedScene
	var mm: CanvasLayer = mm_pk.instantiate() as CanvasLayer if mm_pk != null else null
	var gate_ok: bool = false
	if wm != null and mm != null:
		host.add_child(wm)
		host.add_child(mm)
		wm.open_map()
		var vis_regs: Array[String] = wm.get_visible_region_ids()
		wm.close_map()
		var boss_btn_hidden: bool = true
		for ch: Node in mm.find_children("*", "Button", true, false):
			var b: Button = ch as Button
			if b != null and b.text.contains("BOSS RUSH") and b.visible:
				boss_btn_hidden = false
		gate_ok = (
			GameManager.VERTICAL_SLICE_MODE
			and vis_regs.size() == 2
			and vis_regs.has("vigilia_norte")
			and vis_regs.has("geada_rubra")
			and boss_btn_hidden
		)
		host.remove_child(mm)
		mm.free()
		host.remove_child(wm)
		wm.free()
	GameManager.reset_run("espadachim_arcano")
	AudioManager.stop_all()
	expect_cb.call(
		gate_ok,
		"Fase 6: Vertical Slice oculta Atos II-V no Mapa-Mundi e Boss Rush no Menu sem apagar codigo"
	)
