extends Node

var scene_history: Array[String] = []


func _ready() -> void:
	'''Adds the title scene as the starting scene'''
	scene_history.append('res://scenes/menus/title_screen.tscn')


func change_scene(new_scene: String):
	'''Adds the current scene to the scene history, then changes to the
	next prompted scene.'''
	scene_history.append(get_tree().current_scene.scene_file_path)
	get_tree().change_scene_to_file(new_scene)


func go_back():
	'''Checks the last scene visited, adds that scene to scene history,
	then changes to that scene.'''
	if scene_history.is_empty():
		return

	var previous_scene = scene_history.pop_back()
	scene_history.append(previous_scene)
	get_tree().change_scene_to_file(previous_scene)
