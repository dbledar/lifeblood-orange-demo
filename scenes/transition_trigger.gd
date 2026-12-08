extends Area2D

signal transition_requested(destination_path: String, spawn_name: StringName)

@export_file('*.tscn') var destination_room: String
@export var destination_spawn: StringName


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	'''If a CharacterBody2D under the group player enters the area,
	emit a transition request.'''
	if body.is_in_group('player'):
		transition_requested.emit(destination_room, destination_spawn)
		print(get_parent().name, '/', name, ' -> ', destination_room, ' at ', destination_spawn)
