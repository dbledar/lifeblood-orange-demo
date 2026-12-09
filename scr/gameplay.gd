extends Node2D

@onready var pause_screen: Control = $pause_menus/pause
@onready var settings_screen: Control = $pause_menus/settings
@onready var player: CharacterBody2D = $player
@onready var room_container: Node2D = $room_container
@onready var interact_dialog: AcceptDialog = $interact_dialog

@onready var bass_stem: AudioStreamPlayer = $music_stems/bass
@onready var drum_stem: AudioStreamPlayer = $music_stems/drums
@onready var lead_stem: AudioStreamPlayer = $music_stems/lead
@onready var arpeg_stem: AudioStreamPlayer = $music_stems/arpeg
@onready var pad_stem: AudioStreamPlayer = $music_stems/pad

const GAMEPLAY_SCENE = 'res://scenes/gameplay.tscn'
const ROOM_MUSIC := {
	'spawn_room': ['Pad', 'Arpeg'],
	'open_room': ['Pad', 'Arpeg', 'Bass', 'Lead'],
	'shotgun_hallway': ['Pad', 'Arpeg', 'Lead'],
	'armory': ['Pad'],
	'exit_room': ['Pad', 'Arpeg', 'Bass', 'Lead', 'Drums'],
}

var tools: Array = []
var playtime_before_session := 0
var session_playtime := 0.0
var ending_reached := false
var time_since_last_save := 0.0
var current_room: Node2D
var music_stems: Dictionary


func _ready() -> void:
	pause_screen.visible = false
	settings_screen.visible = false
	MenuMusic.stop()

	pause_screen.settings_requested.connect(_on_settings_requested)
	pause_screen.save_requested.connect(_on_save_requested)
	pause_screen.quit_requested.connect(_on_quit_requested)
	settings_screen.back_requested.connect(_on_settings_back_requested)

	current_room = room_container.get_child(0) as Node2D

	var data: Dictionary = SaveManager.pending_save
	if not data.is_empty():
		tools = data.get('tools', [])
		playtime_before_session = int(data.get('play_time_seconds', 0))
		ending_reached = bool(data.get('ending_reached', false))

		var saved_room_path := str(data.get('room_path', ''))
		if not saved_room_path.is_empty():
			_load_saved_room(saved_room_path)

		player.global_position = data.get('player_position', player.global_position)

	music_stems = {
		'Bass': bass_stem,
		'Drums': drum_stem,
		'Lead': lead_stem,
		'Pad': pad_stem,
		'Arpeg': arpeg_stem,
	}
	for stem in music_stems.values():
		stem.volume_db = -60.0
		stem.play()

	_apply_room_camera_bounds(current_room)
	_connect_room_trigger(current_room)
	_remove_collected_tool_pickup(current_room)
	_set_music_for_room(current_room)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed('ui_cancel') and not event.is_echo():
		if get_tree().paused:
			return

		get_viewport().set_input_as_handled()
		get_tree().paused = true
		AudioSettings.set_pause_low_pass(true)
		pause_screen.visible = true


func _process(delta: float) -> void:
	'''Tracks the time the session has been played and the time
	since the last save was made.'''
	session_playtime += delta
	time_since_last_save += delta


func _apply_room_camera_bounds(room: Node2D) -> void:
	var top_left := room.get_node('camera_bounds/top_left')
	var bottom_right := room.get_node('camera_bounds/bottom_right')
	var camera := player.get_node('camera') as Camera2D

	camera.limit_left = floori(top_left.global_position.x)
	camera.limit_top = floori(top_left.global_position.y)
	camera.limit_right = floori(bottom_right.global_position.x)
	camera.limit_bottom = floori(bottom_right.global_position.y)
	camera.reset_smoothing()


func _connect_room_trigger(room: Node2D) -> void:
	'''Connects the transition trigger Area2D object to room transition logic.'''
	var triggers := room.find_children('transition_trigger*', 'Area2D', true, false)
	if triggers.is_empty():
		push_warning('Room has no transition trigger.')
		return

	for trigger in triggers:
		if trigger.has_signal('transition_requested'):
			trigger.connect('transition_requested', _on_room_transition_requested)


func _load_saved_room(room_path: String) -> void:
	var packed_room := load(room_path) as PackedScene
	if packed_room == null:
		push_warning('Could not load saved room: ' + room_path)
		return

	var saved_room := packed_room.instantiate() as Node2D
	if saved_room == null:
		push_warning('Saved room root must be a Node2d: ' + room_path)
		return

	room_container.add_child(saved_room)
	if is_instance_valid(current_room):
		current_room.queue_free()

	current_room = saved_room


func _on_room_transition_requested(destination: String, spawn_name: StringName) -> void:
	_perform_room_transition.call_deferred(destination, spawn_name)


func _on_save_requested() -> void:
	save_game()


func _on_settings_back_requested() -> void:
	'''When the back button is pressed in settings, hide the settings screen.'''
	pause_screen.visible = true
	settings_screen.visible = false


func _on_settings_requested() -> void:
	'''When settings is requested, show the settings screen.'''
	pause_screen.visible = false
	settings_screen.visible = true


func _on_quit_requested() -> void:
	pause_screen.show_quit_confirm(int(time_since_last_save))


func _perform_room_transition(destination: String, spawn_name: StringName) -> void:
	'''Reads the file saved in each transition trigger and the spawn point
	position and loads them.'''
	var packed_room := load(destination) as PackedScene
	if packed_room == null:
		push_error('Could not load room: ' + destination)
		return

	var next_room := packed_room.instantiate() as Node2D
	room_container.add_child(next_room)

	var spawn_point := next_room.get_node_or_null(str(spawn_name)) as Marker2D
	if spawn_point == null:
		push_error('Spawn point not found: ' + str(spawn_name))
		next_room.queue_free()
		return

	player.global_position = spawn_point.global_position
	_connect_room_trigger(next_room)

	current_room.queue_free()
	current_room = next_room
	_apply_room_camera_bounds(current_room)
	_remove_collected_tool_pickup(current_room)
	_set_music_for_room(current_room)


func _remove_collected_tool_pickup(room: Node2D) -> void:
	var interactables := room.find_children('*', 'Area2D', true, false)
	for interactable in interactables:
		if not interactable.has_method('interact'):
			continue

		if interactable.get('interaction_type') != 'Tool':
			continue

		var tool_id: String = interactable.get('tool_id')
		if tools.has(tool_id):
			interactable.get_parent().visible = false
			interactable.queue_free()


func _set_music_for_room(room: Node2D) -> void:
	var room_name := room.scene_file_path.get_file().get_basename()
	var active_stems: Array = ROOM_MUSIC.get(room_name, [])

	for stem_name in music_stems:
		var stem: AudioStreamPlayer = music_stems[stem_name]
		var target_volume := 0.0 if active_stems.has(stem_name) else -60.0

		var tween := create_tween()
		tween.tween_property(stem, 'volume_db', target_volume, 2.0)


func add_tool(tool_id: String) -> bool:
	if tools.has(tool_id):
		return false

	tools.append(tool_id)
	return true


func save_game() -> void:
	'''When a save is requested, save the game'''
	var total_playtime := playtime_before_session + int(session_playtime)

	var error = SaveManager.save_progress(
		GAMEPLAY_SCENE,
		current_room.scene_file_path,
		player.global_position,
		tools,
		total_playtime,
		ending_reached,
	)

	if error == OK:
		time_since_last_save = 0
		pause_screen.show_save_message()
	else:
		push_warning('Could not save progress.')


func show_interact_dialog(title: String, message: String) -> void:
	interact_dialog.title = title
	interact_dialog.dialog_text = message
	interact_dialog.popup_centered()
