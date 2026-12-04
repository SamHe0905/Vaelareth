extends Node

var _compiled_count: int = 0
var _failed_count: int = 0


func _ready() -> void:
	_scan_dir("res://src")
	print(
		"PARSE_GATE_SUMMARY compiled=%d failed=%d" % [_compiled_count, _failed_count]
	)
	if _failed_count == 0 and _compiled_count > 0:
		print("PARSE_GATE_OK count=%d" % _compiled_count)
		get_tree().quit(0)
	else:
		push_error("PARSE_GATE_FAILED compiled=%d failed=%d" % [_compiled_count, _failed_count])
		get_tree().quit(1)


func _scan_dir(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		push_error("Nao foi possivel abrir diretorio: %s" % path)
		_failed_count += 1
		return
	dir.list_dir_begin()
	var name: String = dir.get_next()
	while not name.is_empty():
		if not name.begins_with("."):
			var full: String = "%s/%s" % [path, name]
			if dir.current_is_dir():
				_scan_dir(full)
			elif name.ends_with(".gd") or name.ends_with(".tscn") or name.ends_with(".tres"):
				var res: Resource = ResourceLoader.load(full)
				if res == null:
					push_error("Falha ao carregar recurso: %s" % full)
					_failed_count += 1
				else:
					_compiled_count += 1
		name = dir.get_next()
	dir.list_dir_end()
