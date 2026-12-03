extends Control

@onready var play_button : Button = $margin/vbox/center/menu/play
@onready var settings_button : Button = $margin/vbox/center/menu/settings
@onready var quit_button : Button = $margin/vbox/center/menu/quit

const SAVES_SCREEN = 'res://scenes/saves_screen.tscn'
const SETTINGS_SCREEN = 'res://scenes/settings_screen.tscn'

func _ready() -> void:
	play_button.pressed.connect(on_button_pressed.bind('play'))
	settings_button.pressed.connect(on_button_pressed.bind('settings'))
	quit_button.pressed.connect(on_button_pressed.bind('quit'))

func on_button_pressed(action : String) -> void:
	match action:
		'play':
			GameManager.change_scene(SAVES_SCREEN)
		'settings':
			GameManager.change_scene(SETTINGS_SCREEN)
		'quit':
			get_tree().quit()
