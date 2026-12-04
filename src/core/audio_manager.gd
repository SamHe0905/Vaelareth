extends Node

const SFX_POOL_SIZE: int = 8
const UI_POOL_SIZE: int = 2

var _music_active: AudioStreamPlayer
var _music_inactive: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _ui_cursor: int = 0
var _music_tween: Tween
var _duck_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_active = _create_player(&"Music")
	_music_inactive = _create_player(&"Music")
	_ambience_player = _create_player(&"Ambience")
	for _i: int in range(SFX_POOL_SIZE):
		_sfx_pool.append(_create_player(&"SFX"))
	for _j: int in range(UI_POOL_SIZE):
		_ui_pool.append(_create_player(&"UI"))
	EventBus.sfx_requested.connect(play_sfx)
	EventBus.ui_sfx_requested.connect(play_ui_sfx)
	EventBus.music_requested.connect(crossfade_music)
	EventBus.ambience_requested.connect(play_ambience)


func _exit_tree() -> void:
	stop_all()


func stop_all() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	for player: AudioStreamPlayer in [_music_active, _music_inactive, _ambience_player]:
		if player != null:
			player.stop()
			player.stream = null
	for sfx_p: AudioStreamPlayer in _sfx_pool:
		sfx_p.stop()
		sfx_p.stream = null
	for ui_p: AudioStreamPlayer in _ui_pool:
		ui_p.stop()
		ui_p.stream = null


func set_bus_volume(bus_name: StringName, linear_value: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		push_error("Barramento de audio inexistente: %s" % bus_name)
		return
	var clamped: float = clampf(linear_value, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_idx, clamped <= 0.0001)
	if clamped > 0.0001:
		AudioServer.set_bus_volume_linear(bus_idx, clamped)


func play_sfx(stream: AudioStream, pitch_jitter: float = 0.05) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	if not _is_headless():
		player.play()


func play_sfx_pitched(stream: AudioStream, pitch_base: float, jitter: float = 0.03) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.pitch_scale = pitch_base + randf_range(-jitter, jitter)
	if not _is_headless():
		player.play()


func play_ui_sfx(stream: AudioStream) -> void:
	play_ui_sfx_pitched(stream, 1.0)


func play_ui_sfx_pitched(stream: AudioStream, pitch: float = 1.0) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _ui_pool[_ui_cursor]
	_ui_cursor = (_ui_cursor + 1) % UI_POOL_SIZE
	player.stream = stream
	player.pitch_scale = clampf(pitch, 0.35, 2.2)
	if not _is_headless():
		player.play()


func crossfade_music(stream: AudioStream, duration: float = 1.0) -> void:
	if stream == null or (_music_active.playing and _music_active.stream == stream):
		return
	if _is_headless():
		_music_active.stream = stream
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_inactive.stream = stream
	_music_inactive.volume_db = -40.0
	_music_inactive.play()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(_music_active, "volume_db", -40.0, duration)
	_music_tween.tween_property(_music_inactive, "volume_db", 0.0, duration)
	var old_player: AudioStreamPlayer = _music_active
	_music_tween.chain().tween_callback(old_player.stop)
	_music_active = _music_inactive
	_music_inactive = old_player


func play_ambience(stream: AudioStream, duration: float = 0.8) -> void:
	if stream == null:
		_ambience_player.stop()
		return
	if _ambience_player.playing and _ambience_player.stream == stream:
		return
	_ambience_player.stream = stream
	if _is_headless():
		return
	_ambience_player.volume_db = -30.0
	_ambience_player.play()
	var tw: Tween = create_tween()
	tw.tween_property(_ambience_player, "volume_db", -6.0, duration)


func duck_music_for_voice(duck_db: float = -5.5, hold_sec: float = 0.6) -> void:
	if not _music_active.playing:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(_music_active, "volume_db", duck_db, 0.08)
	_duck_tween.tween_interval(hold_sec)
	_duck_tween.tween_property(_music_active, "volume_db", 0.0, 0.25)


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _create_player(bus_name: StringName) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p
