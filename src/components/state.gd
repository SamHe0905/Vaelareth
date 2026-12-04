class_name State
extends Node

@warning_ignore("unused_signal")
signal transition_requested(target_state: StringName)

var actor: Node = null


func enter(_prev_state: StringName) -> void:
	pass


func exit() -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass
