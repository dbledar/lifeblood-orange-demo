extends Node2D

@onready var pause_screen = $pause_menus/pause
@onready var settings_screen = $pause_menus/settings


func _ready() -> void:
	pause_screen.visible = false
	settings_screen.visible = false

	pause_screen.settings_requested.connect(_on_settings_requested)
	settings_screen.back_requested.connect(_on_settings_back_requested)


func _on_settings_requested() -> void:
	pause_screen.visible = false
	settings_screen.visible = true


func _on_settings_back_requested() -> void:
	pause_screen.visible = true
	settings_screen.visible = false


func _input(event: InputEvent) -> void:
	if event.is_action_pressed('ui_cancel') and not event.is_echo():
		if get_tree().paused:
			return

		get_viewport().set_input_as_handled()
		get_tree().paused = true
		AudioSettings.set_pause_low_pass(true)
		pause_screen.visible = true
