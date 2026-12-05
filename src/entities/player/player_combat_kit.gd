class_name PlayerCombatKit
extends RefCounted

const SFX_PARRY: AudioStream = preload("res://src/assets/sfx/sfx_syllable.wav")
const SFX_GUARD: AudioStream = preload("res://src/assets/sfx/sfx_ui_confirm.wav")
const SFX_HEAL: AudioStream = preload("res://src/assets/sfx/sfx_heal.wav")
const SFX_CHARGE: AudioStream = preload("res://src/assets/sfx/sfx_attack_3.wav")
const SFX_STEP: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const ASTRAL_BOLT_SCENE: PackedScene = preload("res://src/entities/player/astral_bolt.tscn")

const BASE_PARRY_WINDOW: float = 0.24
const PARRY_COOLDOWN: float = 0.62
const PERFECT_DODGE_WINDOW: float = 0.18
const CHARGE_THRESHOLD: float = 0.38

var parry_window: float = 0.0
var parry_window_max: float = BASE_PARRY_WINDOW
var parry_cooldown: float = 0.0
var perfect_dodge_window: float = 0.0
var perfect_dodge_flash: float = 0.0
var charge_time: float = 0.0
var is_charging: bool = false
var _charge_ready_pinged: bool = false


func tick(player: Player, delta: float) -> void:
	if parry_window > 0.0:
		parry_window = maxf(0.0, parry_window - delta)
	if parry_cooldown > 0.0:
		parry_cooldown = maxf(0.0, parry_cooldown - delta)
	if perfect_dodge_window > 0.0:
		perfect_dodge_window = maxf(0.0, perfect_dodge_window - delta)
	if perfect_dodge_flash > 0.0:
		perfect_dodge_flash = maxf(0.0, perfect_dodge_flash - delta)

	if GameManager.current_state != GameManager.GameState.PLAYING or player.health_component.is_dead:
		is_charging = false
		charge_time = 0.0
		_charge_ready_pinged = false
		return

	if Input.is_action_pressed(&"attack"):
		charge_time += delta
		if charge_time >= 0.16:
			is_charging = true
		if charge_time >= CHARGE_THRESHOLD and not _charge_ready_pinged:
			_charge_ready_pinged = true
			EventBus.impact_ring_requested.emit(
				player.global_position + Vector2(0.0, -10.0), Color(1.0, 0.88, 0.34, 1.0), 0.95
			)
			EventBus.ui_sfx_requested.emit(SFX_GUARD)
	elif is_charging:
		if charge_time >= CHARGE_THRESHOLD:
			execute_charged_attack(player)
		is_charging = false
		charge_time = 0.0
		_charge_ready_pinged = false
	else:
		charge_time = 0.0
		_charge_ready_pinged = false


func is_parrying() -> bool:
	return parry_window > 0.0


func start_perfect_dodge_window() -> void:
	perfect_dodge_window = PERFECT_DODGE_WINDOW


func resolve_attack_direction(player: Player) -> Vector2:
	var move_in: Vector2 = player.get_move_input()
	var fallback: Vector2 = (
		move_in.normalized() if move_in.length_squared() > 0.01 else player.facing_dir.normalized()
	)
	if fallback.length_squared() < 0.01:
		fallback = Vector2.DOWN
	var parent: Node = player.get_parent()
	if parent == null:
		return fallback

	var best_dir: Vector2 = fallback
	var best_score: float = 9999.0
	for child: Node in parent.get_children():
		if not (
			child is FrostWraith
			or child is Act1EnemyBase
			or child is CampaignBoss
			or child is KravokVeyr
		):
			continue
		var hc: HealthComponent = child.get_node_or_null("HealthComponent") as HealthComponent
		if hc == null or hc.is_dead:
			continue
		var n2d: Node2D = child as Node2D
		var diff: Vector2 = n2d.global_position - player.global_position
		var dist: float = diff.length()
		if dist < 1.0 or dist > 120.0:
			continue
		var dir_to: Vector2 = diff / dist
		if move_in.length_squared() > 0.01:
			var align: float = dir_to.dot(move_in.normalized())
			if align < 0.15 and dist > 58.0:
				continue
			var score: float = dist * (1.25 - align * 0.45)
			if score < best_score:
				best_score = score
				best_dir = dir_to
		elif dist < best_score:
			best_score = dist
			best_dir = dir_to
	return best_dir


func try_start_parry(player: Player) -> bool:
	if parry_cooldown > 0.0 or player.health_component.is_dead:
		return false
	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	parry_window_max = BASE_PARRY_WINDOW + float(mods.get("parry_window_flat", 0.0))
	parry_window = parry_window_max
	parry_cooldown = PARRY_COOLDOWN
	player.apply_squash(0.88, 1.14)
	AudioManager.play_sfx_pitched(SFX_GUARD, 1.35, 0.03)
	EventBus.impact_ring_requested.emit(
		player.global_position + Vector2(0.0, -12.0), Color(0.42, 0.94, 1.0, 1.0), 1.05
	)
	return true


func intercept_hit(player: Player, incoming_hitbox: HitboxComponent) -> bool:
	if player.health_component.is_dead:
		return false
	if parry_window > 0.0:
		return _execute_parry(player, incoming_hitbox)
	if perfect_dodge_window > 0.0:
		return _execute_perfect_dodge(player)
	return false


func _execute_parry(player: Player, incoming_hitbox: HitboxComponent) -> bool:
	parry_window = 0.0
	parry_cooldown = 0.0
	var mods: Dictionary = GameManager.progression.get_combat_modifiers()
	var energy_gain: float = 28.0 + float(mods.get("parry_energy_flat", 0.0))
	player.add_energy(energy_gain)
	player.combo_hits += 2
	player.combo_hits_timer = Player.COMBO_DECAY
	player.health_component.trigger_invulnerability(0.34)
	EventBus.combo_updated.emit(player.combo_hits, 1.0)
	EventBus.hitstop_requested.emit(0.062)
	EventBus.camera_shake_requested.emit(4.6, 0.22)
	AudioManager.play_sfx_pitched(SFX_PARRY, 1.25, 0.03)
	var pos: Vector2 = player.global_position + Vector2(0.0, -14.0)
	EventBus.hit_burst_requested.emit(pos, Color(1.0, 0.90, 0.34, 1.0), 16)
	EventBus.impact_ring_requested.emit(pos, Color(1.0, 0.90, 0.34, 1.0), 1.6)
	EventBus.damage_number_requested.emit(pos, "PARRY!", Color(1.0, 0.90, 0.34, 1.0), true)
	EventBus.parry_succeeded.emit(pos)

	var owner_node: Node = incoming_hitbox.get_parent()
	if owner_node is FrostBolt:
		var bolt: FrostBolt = owner_node as FrostBolt
		bolt.reflect_back(maxi(36, player.get_attack_damage(2) * 2))
	elif owner_node is FrostWraith:
		var wraith: FrostWraith = owner_node as FrostWraith
		wraith.apply_stagger(1.8)
	elif owner_node is Act1EnemyBase:
		var act1_enemy: Act1EnemyBase = owner_node as Act1EnemyBase
		act1_enemy.apply_stagger(1.9)
	elif owner_node != null and owner_node.get_parent() is CampaignBoss:
		var boss: CampaignBoss = owner_node.get_parent() as CampaignBoss
		boss.add_poise_damage(100.0)
	elif owner_node is CampaignBoss:
		(owner_node as CampaignBoss).add_poise_damage(100.0)
	elif owner_node != null and owner_node.get_parent() is KravokVeyr:
		(owner_node.get_parent() as KravokVeyr).add_poise_damage(100.0)
	elif owner_node is KravokVeyr:
		(owner_node as KravokVeyr).add_poise_damage(100.0)
	return true


func _execute_perfect_dodge(player: Player) -> bool:
	perfect_dodge_window = 0.0
	perfect_dodge_flash = 0.25
	player.dash_cooldown = 0.0
	player.add_energy(22.0)
	player.combo_hits += 1
	player.combo_hits_timer = Player.COMBO_DECAY
	player.set_skill_cd(0, maxf(0.0, player.get_skill_cd(0) - 1.0), 4.0)
	player.set_skill_cd(1, maxf(0.0, player.get_skill_cd(1) - 1.0), 4.0)
	EventBus.combo_updated.emit(player.combo_hits, 1.0)
	GameManager.trigger_slowmo(0.22, 0.26)
	AudioManager.play_sfx_pitched(SFX_PARRY, 1.52, 0.03)
	var pos: Vector2 = player.global_position + Vector2(0.0, -14.0)
	EventBus.impact_ring_requested.emit(pos, Color(0.36, 0.96, 1.0, 1.0), 1.45)
	EventBus.damage_number_requested.emit(pos, "ESQUIVA!", Color(0.42, 0.96, 1.0, 1.0), true)
	return true


func execute_charged_attack(player: Player) -> void:
	if player.get_parent() == null:
		return
	var sid: String = player.style_data.style_id if player.style_data != null else "espadachim_arcano"
	var dir_n: Vector2 = resolve_attack_direction(player)
	player.facing_dir = dir_n
	var base_dmg: int = maxi(20, int(roundf(float(player.get_attack_damage(2)) * 1.65)))
	var col: Color = Color(1.0, 0.86, 0.32, 1.0)

	AudioManager.play_sfx_pitched(SFX_CHARGE, 0.84, 0.04)
	EventBus.camera_shake_requested.emit(3.8, 0.18)
	player.apply_squash(0.84, 1.20)
	player.emit_footstep_dust(1.25)

	if sid == "guerreiro_midreth":
		EventBus.impact_ring_requested.emit(player.global_position, col, 2.0)
		EventBus.hit_burst_requested.emit(player.global_position, col, 18)
		_damage_enemies_in_radius(player, player.global_position, 64.0, int(roundf(base_dmg * 1.25)))
	elif sid == "arcanista_forca":
		for deg: float in [-28.0, -14.0, 0.0, 14.0, 28.0]:
			_spawn_bolt(player, dir_n.rotated(deg_to_rad(deg)), int(roundf(base_dmg * 0.68)), col)
	else:
		player.velocity = dir_n * 190.0
		EventBus.impact_ring_requested.emit(player.global_position + dir_n * 16.0, col, 1.45)
		_damage_enemies_in_radius(player, player.global_position + dir_n * 22.0, 44.0, base_dmg)
		for deg: float in [-12.0, 12.0]:
			_spawn_bolt(player, dir_n.rotated(deg_to_rad(deg)), int(roundf(base_dmg * 0.72)), col)


func try_use_flask(player: Player) -> bool:
	if player.health_component.is_dead:
		return false
	if player.health_component.current_hp >= player.health_component.max_hp:
		return false
	var prog: PlayerProgression = GameManager.progression
	if prog.flask_charges <= 0:
		EventBus.damage_number_requested.emit(
			player.global_position + Vector2(0.0, -18.0),
			"SEM FRASCO!",
			Color(0.95, 0.44, 0.44, 1.0),
			false
		)
		return false
	prog.flask_charges -= 1
	var heal_pct: float = 0.45 + float(prog.flask_level - 1) * 0.12
	var heal_amt: int = maxi(25, int(roundf(float(player.health_component.max_hp) * heal_pct)))
	player.heal_with_modifiers(heal_amt)
	EventBus.sfx_requested.emit(SFX_HEAL, 0.03)
	EventBus.impact_ring_requested.emit(
		player.global_position + Vector2(0.0, -10.0), Color(0.36, 0.98, 0.62, 1.0), 1.35
	)
	EventBus.flask_changed.emit(prog.flask_charges, prog.get_max_flask_charges())
	return true


func play_biome_footstep(region_id: String) -> void:
	var pitch: float = 0.96
	if (
		region_id == "geada_rubra"
		or region_id == "trono_brumas"
		or region_id == "vigilia_norte"
		or region_id == "cripta_glacial"
	):
		pitch = 0.62
	elif region_id == "dunas_clamor" or region_id == "catacumbas_areia":
		pitch = 0.78
	elif region_id == "forja_ferro" or region_id == "fornalha_oculta":
		pitch = 1.32
	elif (
		region_id == "selva_lamento"
		or region_id == "gruta_biolum"
		or region_id == "raizes_submersas"
	):
		pitch = 0.86
	AudioManager.play_sfx_pitched(SFX_STEP, pitch, 0.08)


func _spawn_bolt(player: Player, dir: Vector2, dmg: int, tint: Color) -> void:
	var bolt: AstralBolt = ASTRAL_BOLT_SCENE.instantiate() as AstralBolt
	if bolt == null:
		return
	bolt.global_position = player.global_position + dir * 14.0 + Vector2(0.0, -12.0)
	bolt.direction = dir
	bolt.bolt_damage = dmg
	bolt.bolt_color = tint
	player.get_parent().add_child(bolt)


func _damage_enemies_in_radius(player: Player, center: Vector2, radius: float, dmg: int) -> void:
	var parent: Node = player.get_parent()
	if parent == null:
		return
	var hits: int = 0
	for child: Node in parent.get_children():
		if child == player or not (child is Node2D):
			continue
		var n2d: Node2D = child as Node2D
		if n2d.global_position.distance_to(center) > radius:
			continue
		var hc: HealthComponent = child.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null and not hc.is_dead:
			var kb_dir: Vector2 = (n2d.global_position - center).normalized()
			if hc.take_damage(dmg, kb_dir * 180.0):
				hits += 1
				if child is CampaignBoss:
					(child as CampaignBoss).add_poise_damage(38.0)
				elif child is KravokVeyr:
					(child as KravokVeyr).add_poise_damage(38.0)
	if hits > 0:
		player.on_skill_hit_enemies(hits)
