class_name PlayerProgression
extends RefCounted

const MAX_LEVEL: int = 30
const DEFAULT_ORIGIN_TRAITS: Array[String] = ["cicatriz_reator", "passo_vento"]

var level: int = 1
var xp: int = 0
var skill_points: int = 1
var max_trait_slots: int = 2
var unlocked_skills: Array[String] = []
var equipped_active_skills: Array[String] = ["corte_astral", ""]
var unlocked_traits: Array[String] = []
var equipped_traits: Array[String] = []
var quest_states: Dictionary = {}
var tracked_quest_id: String = ""
var unlocked_codex: Array[String] = []
var affinities: Dictionary = {}
var defeated_elites: Array[String] = []
var unlocked_relics: Array[String] = []
var equipped_relics: Array[String] = []
var flask_charges: int = 3
var flask_max_charges: int = 3
var flask_level: int = 1
var playtime_sec: float = 0.0


func reset_for_style(style_id: String, origin_traits: Array[String] = []) -> void:
	level = 1
	xp = 0
	skill_points = 1
	max_trait_slots = 2
	var starter: String = SkillRegistry.get_starter_skill_for_style(style_id)
	unlocked_skills = [starter]
	equipped_active_skills = [starter, ""]

	unlocked_traits = []
	for t: Dictionary in TraitRegistry.get_origin_traits():
		var tid: String = str(t.get("id", ""))
		if not tid.is_empty():
			unlocked_traits.append(tid)

	equipped_traits = []
	var chosen: Array[String] = (
		origin_traits if not origin_traits.is_empty() else DEFAULT_ORIGIN_TRAITS
	)
	for tid: String in chosen:
		if unlocked_traits.has(tid) and not equipped_traits.has(tid):
			if equipped_traits.size() < max_trait_slots:
				equipped_traits.append(tid)
	if equipped_traits.is_empty():
		equipped_traits = ["cicatriz_reator", "passo_vento"]

	quest_states = {}
	tracked_quest_id = ""
	unlocked_codex = []
	affinities = {
		"lorian": 20,
		"elara": 20,
		"kora": 15,
		"vesper": 10,
		"aldric": 15,
		"lyra": 10,
		"varek": 10,
		"caldris": 10,
	}
	defeated_elites = []
	unlocked_relics = []
	equipped_relics = []
	flask_max_charges = 3
	flask_level = 1
	flask_charges = 3
	playtime_sec = 0.0


func xp_for_next_level(lv: int = -1) -> int:
	var target_lv: int = level if lv <= 0 else lv
	return 90 + target_lv * 55 + target_lv * target_lv * 6


func add_xp(raw_amount: int, _flags: Dictionary = {}) -> int:
	if raw_amount <= 0 or level >= MAX_LEVEL:
		return 0
	var mods: Dictionary = get_combat_modifiers()
	var mult: float = 1.0 + float(mods.get("xp_pct", 0.0))
	var gained: int = maxi(1, int(roundf(float(raw_amount) * mult)))
	xp += gained
	var levels_gained: int = 0
	while level < MAX_LEVEL and xp >= xp_for_next_level(level):
		xp -= xp_for_next_level(level)
		level += 1
		skill_points += 1
		levels_gained += 1
	EventBus.player_xp_changed.emit(xp, xp_for_next_level(level), level, skill_points)
	if levels_gained > 0:
		EventBus.banner_requested.emit(
			"NIVEL %d ALCANCADO!" % level,
			"+5 HP Max, +2 ATQ e +%d SP! Abra o Grimorio [TAB]." % levels_gained,
			3.4
		)
	return levels_gained


func unlock_skill(skill_id: String, flags: Dictionary) -> bool:
	if unlocked_skills.has(skill_id):
		return false
	var info: Dictionary = SkillRegistry.get_skill(skill_id)
	if info.is_empty() or not SkillRegistry.is_unlockable(skill_id, flags):
		return false
	var cost: int = int(info.get("sp_cost", 1))
	if skill_points < cost:
		return false
	skill_points -= cost
	unlocked_skills.append(skill_id)
	if str(info.get("type", "")) == "active":
		if equipped_active_skills[0].is_empty():
			equipped_active_skills[0] = skill_id
		elif equipped_active_skills[1].is_empty():
			equipped_active_skills[1] = skill_id
	EventBus.skill_unlocked.emit(skill_id)
	EventBus.player_xp_changed.emit(xp, xp_for_next_level(level), level, skill_points)
	EventBus.skills_equipped_changed.emit(
		equipped_active_skills[0], equipped_active_skills[1]
	)
	return true


func equip_active_skill(skill_id: String, slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx > 1 or not unlocked_skills.has(skill_id):
		return false
	var info: Dictionary = SkillRegistry.get_skill(skill_id)
	if str(info.get("type", "")) != "active":
		return false
	var other: int = 1 - slot_idx
	if equipped_active_skills[other] == skill_id:
		equipped_active_skills[other] = equipped_active_skills[slot_idx]
	equipped_active_skills[slot_idx] = skill_id
	EventBus.skills_equipped_changed.emit(
		equipped_active_skills[0], equipped_active_skills[1]
	)
	return true


func has_skill(skill_id: String) -> bool:
	return unlocked_skills.has(skill_id)


func unlock_trait(trait_id: String) -> bool:
	if TraitRegistry.get_trait(trait_id).is_empty() or unlocked_traits.has(trait_id):
		return false
	unlocked_traits.append(trait_id)
	if equipped_traits.size() < max_trait_slots:
		equipped_traits.append(trait_id)
	EventBus.traits_changed.emit()
	return true


func toggle_equip_trait(trait_id: String) -> bool:
	if not unlocked_traits.has(trait_id):
		return false
	if equipped_traits.has(trait_id):
		if equipped_traits.size() <= 1:
			return false
		equipped_traits.erase(trait_id)
		EventBus.traits_changed.emit()
		return true
	if equipped_traits.size() >= max_trait_slots:
		return false
	equipped_traits.append(trait_id)
	EventBus.traits_changed.emit()
	return true


func has_trait(trait_id: String) -> bool:
	return equipped_traits.has(trait_id)


func refresh_story_milestones(flags: Dictionary) -> void:
	var new_slots: int = 2
	if bool(flags.get("faction_chosen", false)) or bool(flags.get("dunas_done", false)):
		new_slots = 3
	if bool(flags.get("solvyrn_met", false)) or bool(flags.get("canion_done", false)):
		new_slots = 4
	if new_slots > max_trait_slots:
		max_trait_slots = new_slots
		EventBus.traits_changed.emit()

	for t: Dictionary in TraitRegistry.get_all_traits():
		var req: String = str(t.get("req_flag", ""))
		var tid: String = str(t.get("id", ""))
		if not req.is_empty() and bool(flags.get(req, false)):
			unlock_trait(tid)


func start_quest(quest_id: String) -> void:
	if quest_states.has(quest_id):
		return
	var q: Dictionary = QuestRegistry.get_side_quest(quest_id)
	if q.is_empty():
		return
	quest_states[quest_id] = "active"
	EventBus.quest_updated.emit(quest_id, "active")
	EventBus.banner_requested.emit(
		"MISSAO ACEITA: " + str(q.get("title", "")).to_upper(),
		str(q.get("summary", "")),
		3.2
	)


func complete_quest(quest_id: String, flags: Dictionary) -> Dictionary:
	var q: Dictionary = QuestRegistry.get_side_quest(quest_id)
	if q.is_empty() or str(quest_states.get(quest_id, "")) == "completed":
		return {"ok": false}
	quest_states[quest_id] = "completed"
	var df: String = str(q.get("done_flag", ""))
	if not df.is_empty():
		flags[df] = true
	var xp_rew: int = int(q.get("xp", 100))
	var core_rew: int = int(q.get("core", 60))
	add_xp(xp_rew, flags)
	EventBus.score_changed.emit(GameManager.score + core_rew)
	var rew_trait: String = str(q.get("reward_trait", ""))
	if not rew_trait.is_empty():
		unlock_trait(rew_trait)
	if tracked_quest_id == quest_id:
		tracked_quest_id = ""
	EventBus.quest_updated.emit(quest_id, "completed")
	EventBus.banner_requested.emit(
		"MISSAO CONCLUIDA: " + str(q.get("title", "")).to_upper(),
		"+%d XP | +%d Fragmentos Core" % [xp_rew, core_rew],
		3.6
	)
	return {"ok": true, "xp": xp_rew, "core": core_rew, "trait": rew_trait}


func record_elite_defeat(hunt_id: String, flags: Dictionary) -> bool:
	if defeated_elites.has(hunt_id):
		return false
	var h: Dictionary = QuestRegistry.get_elite_hunt(hunt_id)
	if h.is_empty():
		return false
	defeated_elites.append(hunt_id)
	var xp_rew: int = int(h.get("xp", 200))
	var core_rew: int = int(h.get("core", 120))
	add_xp(xp_rew, flags)
	EventBus.score_changed.emit(GameManager.score + core_rew)
	EventBus.banner_requested.emit(
		"CACADA CONCLUIDA: " + str(h.get("name", "")).to_upper(),
		"+%d XP | +%d Fragmentos Core" % [xp_rew, core_rew],
		3.6
	)
	return true


func unlock_codex(codex_id: String, flags: Dictionary) -> bool:
	if unlocked_codex.has(codex_id):
		return false
	var entry: Dictionary = CodexRegistry.get_lore_entry(codex_id)
	if entry.is_empty():
		return false
	unlocked_codex.append(codex_id)
	add_xp(35, flags)
	EventBus.codex_unlocked.emit(codex_id, str(entry.get("title", "")))
	if unlocked_codex.size() >= 12 and not bool(flags.get("q16_done", false)):
		complete_quest("q16", flags)
	return true


func add_affinity(char_id: String, delta_val: int) -> void:
	if not affinities.has(char_id):
		affinities[char_id] = 10
	var mods: Dictionary = get_combat_modifiers()
	var bonus_mult: float = 1.0 + (float(mods.get("affinity_pct", 0.0)) if delta_val > 0 else 0.0)
	var final_delta: int = int(roundf(float(delta_val) * bonus_mult))
	var cur: int = int(affinities.get(char_id, 10))
	affinities[char_id] = clampi(cur + final_delta, 0, 100)
	EventBus.affinity_changed.emit(char_id, int(affinities[char_id]))


func get_affinity(char_id: String) -> int:
	return int(affinities.get(char_id, 0))


func get_combat_modifiers() -> Dictionary:
	var mods: Dictionary = TraitRegistry.compute_modifiers(equipped_traits, unlocked_skills, level)
	RelicRegistry.apply_relic_modifiers(equipped_relics, mods)
	return mods


func get_max_flask_charges() -> int:
	var mods: Dictionary = get_combat_modifiers()
	return maxi(1, flask_max_charges + int(roundf(float(mods.get("flask_max_flat", 0.0)))))


func refill_flask() -> void:
	var max_c: int = get_max_flask_charges()
	flask_charges = max_c
	EventBus.flask_changed.emit(flask_charges, max_c)


func upgrade_flask() -> bool:
	if flask_level >= 4:
		return false
	flask_level += 1
	flask_max_charges += 1
	refill_flask()
	return true


func unlock_relic(relic_id: String, show_banner: bool = true) -> bool:
	var info: Dictionary = RelicRegistry.get_relic(relic_id)
	if info.is_empty() or unlocked_relics.has(relic_id):
		return false
	unlocked_relics.append(relic_id)
	if equipped_relics.size() < 2:
		equipped_relics.append(relic_id)
	refill_flask()
	EventBus.relics_changed.emit()
	if show_banner:
		EventBus.banner_requested.emit(
			"RELIQUIA OBTIDA: " + str(info.get("name", "")).to_upper(),
			str(info.get("desc", "")),
			3.4
		)
	return true


func toggle_equip_relic(relic_id: String) -> bool:
	if not unlocked_relics.has(relic_id):
		return false
	if equipped_relics.has(relic_id):
		equipped_relics.erase(relic_id)
		EventBus.relics_changed.emit()
		EventBus.flask_changed.emit(
			mini(flask_charges, get_max_flask_charges()), get_max_flask_charges()
		)
		return true
	if equipped_relics.size() >= 2:
		equipped_relics.pop_front()
	equipped_relics.append(relic_id)
	EventBus.relics_changed.emit()
	EventBus.flask_changed.emit(flask_charges, get_max_flask_charges())
	return true


func respec_skills(style_id: String) -> int:
	var starter: String = SkillRegistry.get_starter_skill_for_style(style_id)
	var refunded: int = 0
	for sid: String in unlocked_skills:
		if sid != starter:
			var info: Dictionary = SkillRegistry.get_skill(sid)
			refunded += int(info.get("sp_cost", 1))
	unlocked_skills = [starter]
	equipped_active_skills = [starter, ""]
	skill_points += refunded
	EventBus.skill_unlocked.emit(starter)
	EventBus.player_xp_changed.emit(xp, xp_for_next_level(level), level, skill_points)
	EventBus.skills_equipped_changed.emit(starter, "")
	return refunded


func to_dict() -> Dictionary:
	return {
		"level": level,
		"xp": xp,
		"skill_points": skill_points,
		"max_trait_slots": max_trait_slots,
		"unlocked_skills": unlocked_skills.duplicate(),
		"equipped_active_skills": equipped_active_skills.duplicate(),
		"unlocked_traits": unlocked_traits.duplicate(),
		"equipped_traits": equipped_traits.duplicate(),
		"quest_states": quest_states.duplicate(true),
		"tracked_quest_id": tracked_quest_id,
		"unlocked_codex": unlocked_codex.duplicate(),
		"affinities": affinities.duplicate(true),
		"defeated_elites": defeated_elites.duplicate(),
		"unlocked_relics": unlocked_relics.duplicate(),
		"equipped_relics": equipped_relics.duplicate(),
		"flask_charges": flask_charges,
		"flask_max_charges": flask_max_charges,
		"flask_level": flask_level,
		"playtime_sec": playtime_sec,
	}


func from_dict(data: Dictionary, style_id: String) -> void:
	reset_for_style(style_id)
	if data.is_empty():
		return
	level = clampi(int(data.get("level", 1)), 1, MAX_LEVEL)
	xp = maxi(0, int(data.get("xp", 0)))
	skill_points = maxi(0, int(data.get("skill_points", 1)))
	max_trait_slots = clampi(int(data.get("max_trait_slots", 2)), 2, 4)
	unlocked_skills = _to_string_array(data.get("unlocked_skills", unlocked_skills))
	var eq_sk: Array[String] = _to_string_array(data.get("equipped_active_skills", []))
	if eq_sk.size() >= 2:
		equipped_active_skills = [eq_sk[0], eq_sk[1]]
	unlocked_traits = _to_string_array(data.get("unlocked_traits", unlocked_traits))
	equipped_traits = _to_string_array(data.get("equipped_traits", equipped_traits))
	var raw_q: Variant = data.get("quest_states", {})
	quest_states = (raw_q as Dictionary).duplicate(true) if raw_q is Dictionary else {}
	tracked_quest_id = str(data.get("tracked_quest_id", ""))
	unlocked_codex = _to_string_array(data.get("unlocked_codex", []))
	var raw_aff: Variant = data.get("affinities", {})
	if raw_aff is Dictionary:
		for k: Variant in (raw_aff as Dictionary).keys():
			affinities[str(k)] = clampi(int((raw_aff as Dictionary)[k]), 0, 100)
	defeated_elites = _to_string_array(data.get("defeated_elites", []))
	unlocked_relics = _to_string_array(data.get("unlocked_relics", []))
	equipped_relics = _to_string_array(data.get("equipped_relics", []))
	flask_max_charges = clampi(int(data.get("flask_max_charges", 3)), 3, 7)
	flask_level = clampi(int(data.get("flask_level", 1)), 1, 4)
	flask_charges = clampi(int(data.get("flask_charges", flask_max_charges)), 0, 8)
	playtime_sec = maxf(0.0, float(data.get("playtime_sec", 0.0)))


func _to_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for item: Variant in (raw as Array):
			out.append(str(item))
	return out
