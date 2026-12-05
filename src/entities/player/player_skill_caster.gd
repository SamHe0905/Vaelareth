class_name PlayerSkillCaster
extends RefCounted

const SFX_ASTRAL: AudioStream = preload("res://src/assets/sfx/sfx_astral_cast.wav")
const SFX_BLAST: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")
const SFX_HEAL: AudioStream = preload("res://src/assets/sfx/sfx_heal.wav")
const SFX_SYLLABLE: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")
const SFX_DASH: AudioStream = preload("res://src/assets/sfx/sfx_dash.wav")
const ASTRAL_BOLT_SCENE: PackedScene = preload("res://src/entities/player/astral_bolt.tscn")


func try_cast_slot(player: Player, slot_idx: int) -> bool:
	if player == null or slot_idx < 0 or slot_idx > 1:
		return false
	if player.get_skill_cd(slot_idx) > 0.0:
		return false
	var skill_id: String = GameManager.progression.equipped_active_skills[slot_idx]
	if skill_id.is_empty() or not GameManager.progression.has_skill(skill_id):
		return false
	var info: Dictionary = SkillRegistry.get_skill(skill_id)
	if info.is_empty():
		return false

	var cost: float = compute_energy_cost(player, info)
	if not player.bm3_active and player.force_energy < cost:
		return false
	if not player.bm3_active:
		player.force_energy = maxf(0.0, player.force_energy - cost)
		EventBus.player_energy_changed.emit(player.force_energy, Player.MAX_ENERGY)

	var cd: float = compute_cooldown(info)
	player.set_skill_cd(slot_idx, cd, cd)
	_execute_skill(player, skill_id, info)
	if GameManager.progression.has_skill("sinergia_elemental"):
		player.grant_enchanted_blade()
	return true


func compute_energy_cost(player: Player, info: Dictionary) -> float:
	var base_cost: float = float(info.get("energy_cost", 24.0))
	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	var mult: float = maxf(0.35, 1.0 + float(mods.get("energy_cost_pct", 0.0)))
	if (
		player != null
		and player.bm3_active
		and GameManager.progression.has_skill("sangue_draconico")
	):
		mult *= 0.50
	return roundf(base_cost * mult)


func compute_cooldown(info: Dictionary) -> float:
	var base_cd: float = float(info.get("cooldown", 4.0))
	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	var mult: float = maxf(0.45, 1.0 + float(mods.get("skill_cd_pct", 0.0)))
	return base_cd * mult


func _execute_skill(player: Player, skill_id: String, info: Dictionary) -> void:
	var dmg_mult: float = float(info.get("damage_mult", 1.5))
	var dmg: int = player.compute_skill_damage(dmg_mult)
	var dir: Vector2 = player.combat_kit.resolve_attack_direction(player)
	player.facing_dir = dir

	if skill_id == "corte_astral":
		_cast_corte_astral(player, dir, dmg)
	elif skill_id == "quebra_bigorna":
		_cast_radial_burst(
			player, dmg, 62.0, Color(1.0, 0.72, 0.28, 1.0), 0.55, 1.8, false
		)
	elif skill_id == "rajada_prisma":
		_cast_rajada_prisma(player, dir, dmg)
	elif skill_id == "pulso_geada":
		_cast_radial_burst(
			player, dmg, 68.0, Color(0.42, 0.94, 1.0, 1.0), 0.35, 3.5, false
		)
	elif skill_id == "passo_eclipse":
		_cast_passo_eclipse(player, dir, dmg)
	elif skill_id == "egide_aurora":
		_cast_egide_aurora(player, dmg)
	elif skill_id == "lanca_ressonancia":
		_cast_lanca_ressonancia(player, dir, dmg)
	elif skill_id == "chama_cinza":
		_cast_radial_burst(
			player, dmg, 84.0, Color(1.0, 0.52, 0.24, 1.0), 0.25, 2.5, true
		)
	elif skill_id == "ruptura_morthalvaer":
		_cast_ruptura_morthalvaer(player, dmg)


func _cast_corte_astral(player: Player, dir: Vector2, dmg: int) -> void:
	player.velocity = dir * 210.0
	player.apply_squash(1.20, 0.84)
	player.spawn_dash_ghost()
	EventBus.sfx_requested.emit(SFX_DASH, 0.08)
	EventBus.sfx_requested.emit(SFX_ASTRAL, 0.04)
	var center: Vector2 = player.global_position + dir * 28.0
	EventBus.impact_ring_requested.emit(center, Color(0.38, 0.94, 1.0, 1.0), 1.35)
	_damage_enemies_in_radius(player, center, 46.0, dmg, true, 0.0, 0.0, false)


func _cast_rajada_prisma(player: Player, dir: Vector2, dmg: int) -> void:
	if player.get_parent() == null:
		return
	var angles: Array[float] = (
		[-28.0, -14.0, 0.0, 14.0, 28.0] if player.bm3_active else [-18.0, 0.0, 18.0]
	)
	var col: Color = Color(0.56, 0.88, 1.0, 1.0)
	for ang: float in angles:
		var bolt: AstralBolt = ASTRAL_BOLT_SCENE.instantiate() as AstralBolt
		if bolt != null:
			var rdir: Vector2 = dir.rotated(deg_to_rad(ang))
			bolt.global_position = player.global_position + rdir * 14.0 + Vector2(0.0, -12.0)
			bolt.direction = rdir
			bolt.speed = 235.0
			bolt.bolt_damage = dmg
			bolt.bolt_color = col
			player.get_parent().add_child(bolt)
	player.apply_squash(0.90, 1.12)
	EventBus.sfx_requested.emit(SFX_ASTRAL, 0.05)


func _cast_passo_eclipse(player: Player, dir: Vector2, dmg: int) -> void:
	player.health_component.trigger_invulnerability(0.40)
	player.spawn_dash_ghost()
	var target: Node2D = _find_nearest_enemy(player, 118.0)
	if target != null:
		var behind: Vector2 = (target.global_position - player.global_position).normalized()
		player.global_position = target.global_position - behind * 18.0
		player.facing_dir = behind
	else:
		player.velocity = dir * 240.0
	var hit_pos: Vector2 = player.global_position + player.facing_dir * 16.0
	EventBus.sfx_requested.emit(SFX_DASH, 0.12)
	EventBus.impact_ring_requested.emit(hit_pos, Color(0.76, 0.34, 1.0, 1.0), 1.4)
	_damage_enemies_in_radius(player, hit_pos, 48.0, dmg, true, 0.0, 0.0, false)


func _cast_egide_aurora(player: Player, dmg: int) -> void:
	var heal_val: int = maxi(12, int(roundf(float(player.health_component.max_hp) * 0.22)))
	player.heal_with_modifiers(heal_val)
	player.activate_aegis_shield(5.0)
	EventBus.sfx_requested.emit(SFX_HEAL, 0.02)
	EventBus.impact_ring_requested.emit(
		player.global_position + Vector2(0.0, -10.0), Color(0.92, 0.78, 1.0, 1.0), 1.55
	)
	_damage_enemies_in_radius(
		player, player.global_position, 52.0, dmg, false, 0.25, 2.0, false
	)


func _cast_lanca_ressonancia(player: Player, dir: Vector2, dmg: int) -> void:
	EventBus.sfx_requested.emit(SFX_ASTRAL, -0.06)
	player.apply_squash(0.86, 1.16)
	if player.get_parent() != null:
		var bolt: AstralBolt = ASTRAL_BOLT_SCENE.instantiate() as AstralBolt
		if bolt != null:
			bolt.global_position = player.global_position + dir * 16.0 + Vector2(0.0, -12.0)
			bolt.direction = dir
			bolt.speed = 310.0
			bolt.lifetime = 0.85
			bolt.bolt_damage = dmg
			bolt.bolt_color = Color(0.36, 0.96, 1.0, 1.0)
			bolt.scale = Vector2(1.45, 1.45)
			player.get_parent().add_child(bolt)
	var mid: Vector2 = player.global_position + dir * 48.0
	var hit_boss: bool = _damage_enemies_in_radius(
		player, mid, 44.0, int(roundf(float(dmg) * 0.55)), false, 0.0, 0.0, true
	)
	if hit_boss:
		player.add_energy(14.0)


func _cast_radial_burst(
	player: Player,
	dmg: int,
	radius: float,
	col: Color,
	slow_pct: float,
	slow_dur: float,
	mark: bool
) -> void:
	player.apply_squash(1.18, 0.84)
	EventBus.sfx_requested.emit(SFX_BLAST, 0.04)
	EventBus.camera_shake_requested.emit(3.6, 0.20)
	EventBus.hit_burst_requested.emit(player.global_position + Vector2(0.0, -10.0), col, 16)
	EventBus.impact_ring_requested.emit(player.global_position + Vector2(0.0, -10.0), col, 1.75)
	_damage_enemies_in_radius(
		player, player.global_position, radius, dmg, mark, slow_pct, slow_dur, false
	)


func _cast_ruptura_morthalvaer(player: Player, dmg: int) -> void:
	AudioManager.duck_music_for_voice(-5.0, 0.6)
	EventBus.sfx_requested.emit(SFX_SYLLABLE, 0.0)
	EventBus.camera_shake_requested.emit(5.2, 0.32)
	var col: Color = Color(1.0, 0.84, 0.36, 1.0)
	EventBus.hit_burst_requested.emit(player.global_position + Vector2(0.0, -12.0), col, 24)
	EventBus.impact_ring_requested.emit(player.global_position + Vector2(0.0, -12.0), col, 2.2)
	if player.bm3_active:
		player.bm3_timer = minf(player.bm3_max_duration, player.bm3_timer + 2.0)
	if player.get_parent() != null:
		for child: Node in player.get_parent().get_children():
			if child is FrostBolt:
				var fb: FrostBolt = child as FrostBolt
				if fb.global_position.distance_to(player.global_position) <= 130.0:
					fb.queue_free()
	_damage_enemies_in_radius(player, player.global_position, 108.0, dmg, true, 0.40, 3.0, true)


func _find_nearest_enemy(player: Player, max_dist: float) -> Node2D:
	if player.get_parent() == null:
		return null
	var best: Node2D = null
	var best_d: float = max_dist
	for node: Node in player.get_parent().get_children():
		if node is FrostWraith and not (node as FrostWraith).health_component.is_dead:
			var d: float = (node as Node2D).global_position.distance_to(player.global_position)
			if d < best_d:
				best_d = d
				best = node as Node2D
		elif node is Act1EnemyBase and not (node as Act1EnemyBase).health_component.is_dead:
			var da: float = (node as Node2D).global_position.distance_to(player.global_position)
			if da < best_d:
				best_d = da
				best = node as Node2D
		elif node is CampaignBoss or node is KravokVeyr:
			var d2: float = (node as Node2D).global_position.distance_to(player.global_position)
			if d2 < best_d:
				best_d = d2
				best = node as Node2D
	return best


func _damage_enemies_in_radius(
	player: Player,
	center: Vector2,
	radius: float,
	dmg: int,
	apply_mark: bool,
	slow_pct: float,
	slow_dur: float,
	detonate_mark: bool
) -> bool:
	if player.get_parent() == null:
		return false
	var hit_count: int = 0
	var hit_boss: bool = false
	for node: Node in player.get_parent().get_children():
		if node is FrostWraith:
			var w: FrostWraith = node as FrostWraith
			var in_r: bool = w.global_position.distance_to(center) <= radius
			if not w.health_component.is_dead and in_r:
				var final_dmg: int = dmg
				if detonate_mark and w.is_marked():
					final_dmg = int(roundf(float(dmg) * 1.45))
				var kb: Vector2 = (w.global_position - player.global_position).normalized() * 145.0
				if w.receive_skill_damage(final_dmg, kb):
					hit_count += 1
				if apply_mark:
					w.apply_mark(4.0)
				if slow_pct > 0.0:
					w.apply_slow(slow_pct, slow_dur)
		elif node is Act1EnemyBase:
			var a1: Act1EnemyBase = node as Act1EnemyBase
			var in_a1: bool = a1.global_position.distance_to(center) <= radius
			if not a1.health_component.is_dead and in_a1:
				var a1_dmg: int = dmg
				if detonate_mark and a1.is_marked():
					a1_dmg = int(roundf(float(dmg) * 1.45))
				var kb_a1: Vector2 = (a1.global_position - player.global_position).normalized() * 145.0
				if a1.receive_skill_damage(a1_dmg, kb_a1):
					hit_count += 1
				if apply_mark:
					a1.apply_mark(4.0)
				if slow_pct > 0.0:
					a1.apply_slow(slow_pct, slow_dur)
		elif node is CampaignBoss:
			var cb: CampaignBoss = node as CampaignBoss
			var in_b: bool = cb.global_position.distance_to(center) <= radius + 22.0
			if not cb.health_component.is_dead and in_b:
				var boss_dmg: int = int(roundf(float(dmg) * (1.0 + player.get_boss_dmg_bonus())))
				if cb.health_component.take_damage(boss_dmg, Vector2.ZERO):
					hit_count += 1
					hit_boss = true
		elif node is KravokVeyr:
			var kv: KravokVeyr = node as KravokVeyr
			var in_k: bool = kv.global_position.distance_to(center) <= radius + 24.0
			if not kv.health_component.is_dead and in_k:
				var kv_dmg: int = int(roundf(float(dmg) * (1.0 + player.get_boss_dmg_bonus())))
				if kv.health_component.take_damage(kv_dmg, Vector2.ZERO):
					kv.add_poise_damage(26.0)
					hit_count += 1
					hit_boss = true
	if hit_count > 0:
		player.on_skill_hit_enemies(hit_count)
	return hit_boss
