extends Node


func _ready() -> void:
	AudioManager.set_bus_volume(&"Master", float(SaveManager.get_setting("audio", "master", 0.85)))
	AudioManager.set_bus_volume(&"Music", float(SaveManager.get_setting("audio", "music", 0.70)))
	AudioManager.set_bus_volume(&"SFX", float(SaveManager.get_setting("audio", "sfx", 0.85)))
	AudioManager.set_bus_volume(
		&"Ambience", float(SaveManager.get_setting("audio", "ambience", 0.65))
	)
	AudioManager.set_bus_volume(&"UI", float(SaveManager.get_setting("audio", "ui", 0.80)))

	var fs_enabled: bool = bool(SaveManager.get_setting("video", "fullscreen", false))
	var crt_enabled: bool = bool(SaveManager.get_setting("video", "crt_pvm", true))
	var crt_strength: float = float(SaveManager.get_setting("video", "crt_intensity", 1.0))
	GameManager.apply_fullscreen(fs_enabled)
	GameManager.apply_crt(crt_enabled)
	GameManager.apply_crt_intensity(crt_strength)
	call_deferred(&"_go_to_menu")


func _go_to_menu() -> void:
	GameManager.change_scene(GameManager.MAIN_MENU_SCENE, GameManager.GameState.MAIN_MENU)
