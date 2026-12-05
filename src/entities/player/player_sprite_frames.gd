class_name PlayerSpriteFrames
extends RefCounted

const CELL_SIZE: int = 64
const DIRS: Array[String] = ["down", "up", "right", "left"]

const ANIM_SPECS: Array[Dictionary] = [
	{"name": "idle", "cols": [0, 1, 2], "fps": 5.0, "loop": true},
	{"name": "walk", "cols": [3, 4, 5, 6], "fps": 10.5, "loop": true},
	{"name": "attack1", "cols": [7, 8, 9], "fps": 15.0, "loop": false},
	{"name": "attack2", "cols": [10, 11, 12], "fps": 15.0, "loop": false},
	{"name": "attack3", "cols": [13, 14, 15], "fps": 13.0, "loop": false},
	{"name": "dash", "cols": [16, 17], "fps": 12.0, "loop": true},
	{"name": "hurt", "cols": [18, 19], "fps": 10.0, "loop": false},
	{"name": "dead", "cols": [20, 21, 22], "fps": 7.0, "loop": false},
]


static func build(sheet: Texture2D) -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation(&"default"):
		sf.remove_animation(&"default")
	if sheet == null:
		return sf
	for row_idx: int in range(DIRS.size()):
		var dir_key: String = DIRS[row_idx]
		for spec: Dictionary in ANIM_SPECS:
			var anim_name: StringName = StringName("%s_%s" % [str(spec["name"]), dir_key])
			sf.add_animation(anim_name)
			sf.set_animation_speed(anim_name, float(spec["fps"]))
			sf.set_animation_loop(anim_name, bool(spec["loop"]))
			var cols_raw: Variant = spec["cols"]
			if cols_raw is Array:
				for col_v: Variant in (cols_raw as Array):
					var col_idx: int = int(col_v)
					var atlas: AtlasTexture = AtlasTexture.new()
					atlas.atlas = sheet
					atlas.region = Rect2(
						float(col_idx * CELL_SIZE),
						float(row_idx * CELL_SIZE),
						float(CELL_SIZE),
						float(CELL_SIZE)
					)
					sf.add_frame(anim_name, atlas)
	return sf


static func dir_name_from_vec(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "left" if v.x < 0.0 else "right"
	return "up" if v.y < 0.0 else "down"
