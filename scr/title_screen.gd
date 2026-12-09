extends Control

@onready var play_button: Button = $margin/vbox/center/menu/play
@onready var settings_button: Button = $margin/vbox/center/menu/settings
@onready var quit_button: Button = $margin/vbox/center/menu/quit
@onready var settings: Control = $settings

const SAVES_SCREEN = 'res://scenes/menus/saves_screen.tscn'


func _ready() -> void:
	play_button.pressed.connect(on_button_pressed.bind('play'))
	settings_button.pressed.connect(on_button_pressed.bind('settings'))
	quit_button.pressed.connect(on_button_pressed.bind('quit'))
	settings.visible = false

	settings.back_requested.connect(_on_settings_back_requested)


func on_button_pressed(action: String) -> void:
	'''Uses match case to determine which button was pressed.'''
	match action:
		'play':
			GameManager.change_scene(SAVES_SCREEN)
		'settings':
			$margin.visible = false
			settings.visible = true
		'quit':
			get_tree().quit()


func _on_settings_back_requested() -> void:
	settings.visible = false
	$margin.visible = true
