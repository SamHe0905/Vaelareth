class_name ArcherShootState
extends State

const FROST_BOLT_SCENE: PackedScene = preload(
	"res://src/entities/enemies/kravok_veyr/frost_bolt.tscn"
)
const SFX_AIM: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_SHOOT: AudioStream = preload("res://src/assets/sfx/sfx_astral_cast.wav")
const AIM_DUR: float = 0.48
const RECOVER_DUR: float = 0.36

var _timer: float = 0.0
var _fired: bool = false
var _aim_dir: Vector2 = Vector2.DOWN


func enter(_prev_state: StringName) -> void:
	_timer = 0.0
	_fired = false
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	e.velocity = Vector2.ZERO
	_update_aim(e)
	AudioManager.play_sfx_pitched(SFX_AIM, 1.70, 0.04)


func exit() -> void:
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null and e.telegraph_overlay != null:
		e.telegraph_overlay.clear_telegraph()


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		transition_requested.emit(&"Kite")
		return
	e.velocity = Vector2.ZERO
	e.move_and_slide()
	_timer += delta
	if not _fired:
		if _timer < AIM_DUR * 0.72:
			_update_aim(e)
		if e.telegraph_overlay != null:
			e.telegraph_overlay.set_telegraph(
				_aim_dir, _timer / AIM_DUR, false, 34.0, Color(0.40, 0.90, 1.0, 1.0)
			)
		if _timer >= AIM_DUR:
			_fired = true
			_timer = 0.0
			if e.telegraph_overlay != null:
				e.telegraph_overlay.clear_telegraph()
			_fire_frost_bolt(e)
	elif _timer >= RECOVER_DUR:
		var pl: Node2D = e.find_player()
		if pl != null and e.global_position.distance_to(pl.global_position) < 88.0:
			transition_requested.emit(&"Retreat")
		else:
			transition_requested.emit(&"Kite")


func _update_aim(e: Act1EnemyBase) -> void:
	var pl: Node2D = e.find_player()
	if pl != null:
		var d: Vector2 = pl.global_position - e.global_position
		if d.length_squared() > 0.01:
			_aim_dir = d.normalized()
	if e.sprite != null and absf(_aim_dir.x) > 0.05:
		e.sprite.flip_h = _aim_dir.x < 0.0


func _fire_frost_bolt(e: Act1EnemyBase) -> void:
	if e.get_parent() == null:
		return
	var bolt: FrostBolt = FROST_BOLT_SCENE.instantiate() as FrostBolt
	if bolt == null:
		return
	bolt.global_position = e.global_position + _aim_dir * 12.0 + Vector2(0.0, -12.0)
	bolt.direction = _aim_dir
	bolt.speed = 138.0
	bolt.lifetime = 2.6
	e.get_parent().add_child(bolt)
	bolt.hitbox.damage = e.get_effective_damage()
	AudioManager.play_sfx_pitched(SFX_SHOOT, 1.25, 0.05)
