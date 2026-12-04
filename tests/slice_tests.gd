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
