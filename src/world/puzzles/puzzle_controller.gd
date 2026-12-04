class_name PuzzleController
extends Node

signal puzzle_solved(puzzle_id: String)

enum PuzzleMode { SEQUENCE, TIMED_RELAYS, PRESSURE_PLATES }

var puzzle_id: String = ""
var solved_flag: String = ""
var mode: PuzzleMode = PuzzleMode.SEQUENCE
var is_solved: bool = false

var _gate: RuneBarrierGate = null
var _pillars: Array[RuneOrderPillar] = []
var _relays: Array[TimedRelayCrystal] = []
var _plates: Array[FloorPressurePlate] = []
var _blocks: Array[PushRuneBlock] = []
var _seq_cursor: int = 0


func setup_sequence(
	pid: String, flag_name: String, gate: RuneBarrierGate, pillars: Array[RuneOrderPillar]
) -> void:
	puzzle_id = pid
	solved_flag = flag_name
	mode = PuzzleMode.SEQUENCE
	_gate = gate
	_pillars = pillars
	_seq_cursor = 0
	for p: RuneOrderPillar in _pillars:
		p.pillar_triggered.connect(_on_pillar_triggered)
	if not solved_flag.is_empty() and GameManager.get_flag(solved_flag):
		_restore_solved()
	elif _gate != null:
		_gate.set_progress(0, _pillars.size())


func setup_timed_relays(
	pid: String, flag_name: String, gate: RuneBarrierGate, relays: Array[TimedRelayCrystal]
) -> void:
	puzzle_id = pid
	solved_flag = flag_name
	mode = PuzzleMode.TIMED_RELAYS
	_gate = gate
	_relays = relays
	for r: TimedRelayCrystal in _relays:
		r.relay_state_changed.connect(_on_relay_changed)
	if not solved_flag.is_empty() and GameManager.get_flag(solved_flag):
		_restore_solved()
	elif _gate != null:
		_gate.set_progress(0, _relays.size())


func setup_pressure_plates(
	pid: String,
	flag_name: String,
	gate: RuneBarrierGate,
	plates: Array[FloorPressurePlate],
	blocks: Array[PushRuneBlock]
) -> void:
	puzzle_id = pid
	solved_flag = flag_name
	mode = PuzzleMode.PRESSURE_PLATES
	_gate = gate
	_plates = plates
	_blocks = blocks
	for pl: FloorPressurePlate in _plates:
		pl.plate_activated.connect(_on_plate_activated)
	if not solved_flag.is_empty() and GameManager.get_flag(solved_flag):
		_restore_solved()
	elif _gate != null:
		_gate.set_progress(0, _plates.size())


func _on_pillar_triggered(step_idx: int) -> void:
	if is_solved:
		return
	if step_idx == _seq_cursor:
		for p: RuneOrderPillar in _pillars:
			if p.step_index == step_idx:
				p.set_lit(true)
		_seq_cursor += 1
		if _gate != null:
			_gate.set_progress(_seq_cursor, _pillars.size())
		if _seq_cursor >= _pillars.size():
			_complete_puzzle()
	else:
		_seq_cursor = 0
		for p: RuneOrderPillar in _pillars:
			p.flash_error()
		if _gate != null:
			_gate.set_progress(0, _pillars.size())


func _on_relay_changed(_relay_id: int, _active: bool) -> void:
	if is_solved:
		return
	var lit_count: int = 0
	for r: TimedRelayCrystal in _relays:
		if r.is_active:
			lit_count += 1
	if _gate != null:
		_gate.set_progress(lit_count, _relays.size())
	if lit_count >= _relays.size() and not _relays.is_empty():
		for r: TimedRelayCrystal in _relays:
			r.lock_solved()
		_complete_puzzle()


func _on_plate_activated(_plate_id: int) -> void:
	if is_solved:
		return
	var pressed: int = 0
	for pl: FloorPressurePlate in _plates:
		if pl.is_pressed:
			pressed += 1
	if _gate != null:
		_gate.set_progress(pressed, _plates.size())
	if pressed >= _plates.size() and not _plates.is_empty():
		_complete_puzzle()


func _complete_puzzle() -> void:
	is_solved = true
	if not solved_flag.is_empty():
		GameManager.set_flag(solved_flag, true)
	if _gate != null:
		_gate.open_gate(false)
	EventBus.banner_requested.emit(
		"ENIGMA RESOLVIDO!",
		"A barreira runica se dissipou — passagem liberada!",
		2.8
	)
	puzzle_solved.emit(puzzle_id)


func _restore_solved() -> void:
	is_solved = true
	for p: RuneOrderPillar in _pillars:
		p.set_lit(true)
	for r: TimedRelayCrystal in _relays:
		r.lock_solved()
	for i: int in range(_plates.size()):
		_plates[i].set_pressed_state(true, true)
		if i < _blocks.size():
			_blocks[i].lock_to_position(_plates[i].global_position)
	if _gate != null:
		_gate.open_gate(true)
