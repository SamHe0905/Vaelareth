extends Node

const SETTINGS_PATH: String = "user://settings.cfg"
const SAVE_DIR: String = "user://saves"
const SCHEMA_VERSION: int = 3

var _config: ConfigFile = ConfigFile.new()


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var err: Error = _config.load(SETTINGS_PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_warning("Falha ao carregar %s (erro %d); a usar padroes." % [SETTINGS_PATH, err])


func set_setting(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)


func get_setting(section: String, key: String, default_value: Variant) -> Variant:
	return _config.get_value(section, key, default_value)


func save_settings() -> Error:
	return _config.save(SETTINGS_PATH)


func get_slot_path(slot: int, base_dir: String = SAVE_DIR) -> String:
	return "%s/save_slot_%d.json" % [base_dir, slot]


func has_slot(slot: int, base_dir: String = SAVE_DIR) -> bool:
	var target: String = ProjectSettings.globalize_path(get_slot_path(slot, base_dir))
	return FileAccess.file_exists(target) or FileAccess.file_exists(target + ".bak")


func save_slot(slot: int, payload: Dictionary, base_dir: String = SAVE_DIR) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))
	var envelope: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"data": payload,
	}
	var target: String = ProjectSettings.globalize_path(get_slot_path(slot, base_dir))
	var tmp: String = target + ".tmp"
	var bak: String = target + ".bak"

	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Erro ao abrir temporario %s: %d" % [tmp, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(envelope, "\t"))
	file.flush()
	file.close()

	if FileAccess.file_exists(target):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		var bak_err: Error = DirAccess.rename_absolute(target, bak)
		if bak_err != OK:
			push_warning("Falha ao criar backup %s (erro %d)" % [bak, bak_err])

	var swap_err: Error = DirAccess.rename_absolute(tmp, target)
	if swap_err != OK:
		DirAccess.remove_absolute(tmp)
		push_error("Falha na troca atomica %s: erro %d" % [target, swap_err])
		return false
	return true


func load_slot(slot: int, base_dir: String = SAVE_DIR) -> Dictionary:
	var target: String = ProjectSettings.globalize_path(get_slot_path(slot, base_dir))
	var parsed: Dictionary = _read_and_parse_json(target)
	if not parsed.is_empty():
		return _migrate_schema(parsed)

	var bak: String = target + ".bak"
	if FileAccess.file_exists(bak):
		push_warning("Save principal ilegivel; a recuperar de %s" % bak)
		var recovered: Dictionary = _read_and_parse_json(bak)
		if not recovered.is_empty():
			DirAccess.copy_absolute(bak, target)
			return _migrate_schema(recovered)
	return {}


func _read_and_parse_json(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {}
	var file: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		return {}
	var raw: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	var err: Error = json.parse(raw)
	if err != OK or not (json.data is Dictionary):
		push_error(
			"JSON invalido em %s (linha %d): %s"
			% [abs_path, json.get_error_line(), json.get_error_message()]
		)
		return {}
	return json.data as Dictionary


func _migrate_schema(envelope: Dictionary) -> Dictionary:
	var version: int = int(envelope.get("schema_version", 0))
	var raw_data: Variant = envelope.get("data", {})
	var data: Dictionary = raw_data as Dictionary if raw_data is Dictionary else {}
	if version < 1:
		version = 1
	if version < 2:
		if not data.has("current_region_id"):
			data["current_region_id"] = "geada_rubra"
		if not data.has("weapon_tier"):
			data["weapon_tier"] = 0
		if not data.has("faction_id"):
			data["faction_id"] = ""
		if not data.has("vesper_fate"):
			data["vesper_fate"] = ""
		if not data.has("solvyrn_fate"):
			data["solvyrn_fate"] = ""
		if not data.has("story_flags"):
			data["story_flags"] = {}
		if not data.has("unlocked_regions"):
			data["unlocked_regions"] = ["geada_rubra"]
		version = 2
	if version < 3:
		if not data.has("progression"):
			data["progression"] = {}
		version = 3
	if data.has("score"):
		data["score"] = int(data.get("score", 0))
	if data.has("player_hp"):
		data["player_hp"] = int(data.get("player_hp", 100))
	if data.has("weapon_tier"):
		data["weapon_tier"] = clampi(int(data.get("weapon_tier", 0)), 0, 5)
	if not (data.get("story_flags", {}) is Dictionary):
		data["story_flags"] = {}
	if not (data.get("unlocked_regions", []) is Array):
		data["unlocked_regions"] = ["geada_rubra"]
	if not data.has("progression") or not (data.get("progression", {}) is Dictionary):
		data["progression"] = {}
	else:
		var prog: Dictionary = data["progression"] as Dictionary
		if prog.has("level"):
			prog["level"] = int(prog.get("level", 1))
		if prog.has("xp"):
			prog["xp"] = int(prog.get("xp", 0))
		if prog.has("skill_points"):
			prog["skill_points"] = int(prog.get("skill_points", 1))
		if prog.has("max_trait_slots"):
			prog["max_trait_slots"] = int(prog.get("max_trait_slots", 2))
	envelope["schema_version"] = version
	envelope["data"] = data
	return envelope
