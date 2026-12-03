extends Node2D

@onready var pause_screen: Control = $pause_menus/pause
@onready var settings_screen: Control = $pause_menus/settings
@onready var player: CharacterBody2D = $player

var tools: Array = []
var playtime_before_session := 0
var session_playtime := 0.0
var ending_reached := false
var time_since_last_save := 0.0


func _ready() -> void:
	pause_screen.visible = false
	settings_screen.visible = false

	pause_screen.settings_requested.connect(_on_settings_requested)
	pause_screen.save_requested.connect(_on_save_requested)
	pause_screen.quit_requested.connect(_on_quit_requested)
	settings_screen.back_requested.connect(_on_settings_back_requested)

	var data: Dictionary = SaveManager.pending_save
	if not data.is_empty():
		player.position = data.get('player_position', player.position)
		tools = data.get('tools', [])
		playtime_before_session = int(data.get('play_time_seconds', 0))
		ending_reached = bool(data.get('ending_reached', false))


func _process(delta: float) -> void:
	session_playtime += delta
	time_since_last_save += delta


func _on_settings_requested() -> void:
	pause_screen.visible = false
	settings_screen.visible = true


func _on_settings_back_requested() -> void:
	pause_screen.visible = true
	settings_screen.visible = false


func _on_save_requested() -> void:
	var total_playtime := playtime_before_session + int(session_playtime)
	var room_path := get_tree().current_scene.scene_file_path

	var error = SaveManager.save_progress(
		room_path,
		player.position,
		tools,
		total_playtime,
		ending_reached,
	)

	if error == OK:
		time_since_last_save = 0
		pause_screen.show_save_message()
	else:
		push_warning('Could not save progress.')


func _on_quit_requested() -> void:
	pause_screen.show_quit_confirm(int(time_since_last_save))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed('ui_cancel') and not event.is_echo():
		if get_tree().paused:
			return

		get_viewport().set_input_as_handled()
		get_tree().paused = true
		AudioSettings.set_pause_low_pass(true)
		pause_screen.visible = true
