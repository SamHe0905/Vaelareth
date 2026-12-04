extends State

const DEATH_ANIM_SEC: float = 0.55

var _elapsed: float = 0.0
var _emitted: bool = false


func enter(_prev_state: StringName) -> void:
	var p: Player = actor as Player
	if p == null:
		return
	_elapsed = 0.0
	_emitted = false
	p.velocity = Vector2.ZERO
	p.hitbox.deactivate()
	p.hide_slash_vfx()
	p.apply_squash(1.18, 0.80)
	p.update_sprite_pose(&"dead", 0.0)
	EventBus.hit_burst_requested.emit(
		p.global_position + Vector2(0.0, -10.0), Color(0.95, 0.34, 0.45, 1.0), 14
	)
	if DisplayServer.get_name() == "headless":
		_emitted = true
		EventBus.player_died.emit()


func physics_update(delta: float) -> void:
	var p: Player = actor as Player
	if p == null or _emitted:
		return
	_elapsed += delta
	p.sprite.modulate.a = clampf(1.0 - (_elapsed / DEATH_ANIM_SEC) * 0.75, 0.25, 1.0)
	if _elapsed >= DEATH_ANIM_SEC:
		_emitted = true
		EventBus.player_died.emit()
