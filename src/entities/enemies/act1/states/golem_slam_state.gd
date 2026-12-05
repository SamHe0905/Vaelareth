class_name GolemSlamState
extends State

const SFX_WINDUP: AudioStream = preload("res://src/assets/sfx/sfx_ui_move.wav")
const SFX_SLAM: AudioStream = preload("res://src/assets/sfx/sfx_eclipse_blast.wav")
const WINDUP_DUR: float = 0.65
const SLAM_RADIUS: float = 48.0

var _timer: float = 0.0


func enter(_prev_state: StringName) -> void:
	_timer = 0.0
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null:
		e.velocity = Vector2.ZERO
	AudioManager.play_sfx_pitched(SFX_WINDUP, 0.52, 0.04)


func exit() -> void:
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e != null and e.telegraph_overlay != null:
		e.telegraph_overlay.clear_telegraph()
	if e != null and e.sprite != null:
		e.sprite.scale = Vector2.ONE


func physics_update(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	var e: Act1EnemyBase = actor as Act1EnemyBase
	if e == null:
		return
	if e.stagger_timer > 0.0:
		transition_requested.emit(&"PunishWindow")
		return
	e.velocity = Vector2.ZERO
	e.move_and_slide()
	_timer += delta
	var prog: float = clampf(_timer / WINDUP_DUR, 0.0, 1.0)
	if e.sprite != null:
		e.sprite.scale = Vector2(1.0 - 0.10 * prog, 1.0 + 0.14 * prog)
	if e.telegraph_overlay != null:
		e.telegraph_overlay.set_telegraph(
			Vector2.DOWN, prog, true, SLAM_RADIUS, Color(1.0, 0.24, 0.28, 1.0)
		)
	if _timer >= WINDUP_DUR:
		_detonate_slam(e)
		transition_requested.emit(&"PunishWindow")


func _detonate_slam(e: Act1EnemyBase) -> void:
	if e.telegraph_overlay != null:
		e.telegraph_overlay.clear_telegraph()
	AudioManager.play_sfx_pitched(SFX_SLAM, 0.72, 0.04)
	EventBus.camera_shake_requested.emit(4.2, 0.24)
	EventBus.impact_ring_requested.emit(e.global_position, Color(0.55, 0.88, 1.0, 1.0), 1.85)
	EventBus.hit_burst_requested.emit(e.global_position, Color(0.65, 0.92, 1.0, 1.0), 16)
	var pl: Node2D = e.find_player()
	if pl == null:
		return
	var dist: float = e.global_position.distance_to(pl.global_position)
	if dist <= SLAM_RADIUS:
		var hc: HealthComponent = pl.get_node_or_null("HealthComponent") as HealthComponent
		var hb: HurtboxComponent = pl.get_node_or_null("HurtboxComponent") as HurtboxComponent
		if hb != null and hb.parry_interceptor.is_valid():
			e.hitbox.damage = e.get_effective_damage()
			if bool(hb.parry_interceptor.call(e.hitbox)):
				return
		if hc != null and not hc.is_dead:
			var kb_dir: Vector2 = (pl.global_position - e.global_position).normalized()
			hc.take_damage(e.get_effective_damage(), kb_dir * 200.0)
