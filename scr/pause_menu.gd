extends Control

const TITLE_SCREEN = 'res://scenes/title_screen.tscn'
const SETTINGS_SCREEN = 'res://scenes/settings_screen.tscn'

@onready var resume_button : Button = $margin/vbox/center/menu/resume
@onready var settings_button : Button = $margin/vbox/center/menu/settings
@onready var save_button : Button = $margin/vbox/center/menu/save
@onready var quit_button : Button = $margin/vbox/center/menu/quit

func _ready() -> void:
	resume_button.pressed.connect(on_resume_pressed)
	settings_button.pressed.connect(on_settings_pressed)
	save_button.pressed.connect(on_save_pressed)
	quit_button.pressed.connect(on_quit_pressed)

func on_resume_pressed() -> void:
	GameManager.go_back()

func on_settings_pressed() -> void:
	GameManager.change_scene(SETTINGS_SCREEN)

func on_save_pressed() -> void:
	return

func on_quit_pressed() -> void:
	GameManager.change_scene(TITLE_SCREEN)
