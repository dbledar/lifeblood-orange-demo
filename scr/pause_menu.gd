extends Control

const TITLE_SCREEN = 'res://scenes/title_screen.tscn'
const SETTINGS_SCREEN = 'res://scenes/settings_screen.tscn'

@onready var resume_button: Button = $margin/vbox/center/menu/resume
@onready var settings_button: Button = $margin/vbox/center/menu/settings
@onready var save_button: Button = $margin/vbox/center/menu/save
@onready var quit_button: Button = $margin/vbox/center/menu/quit

@onready var save_message: Label = $save_message
@onready var message_timer: Timer = $save_message/timer
@onready var quit_confirm: ConfirmationDialog = $quit_confirmation

signal settings_requested
signal save_requested
signal quit_requested


func _ready() -> void:
	message_timer.timeout.connect(
		func():
			save_message.hide(),
	)

	save_message.hide()
	resume_button.pressed.connect(on_resume_pressed)
	settings_button.pressed.connect(on_settings_pressed)
	save_button.pressed.connect(on_save_pressed)
	quit_button.pressed.connect(on_quit_pressed)
	quit_confirm.confirmed.connect(on_quit_confirmed)


func show_save_message() -> void:
	save_message.show()
	message_timer.start()


func show_quit_confirm(time_since_last_save: int) -> void:
	print('Quit confirmation requested to be shown.')
	quit_confirm.dialog_text = (
		'Are you sure you want to quit?\nTime since last save: %s'
		% format_play_time(time_since_last_save)
	)
	quit_confirm.visible = true


func format_play_time(total_seconds: int) -> String:
	'''Formats play time to hour:minute:second'''
	var hours := int(total_seconds / 3600.0)
	var minutes := int((total_seconds % 3600) / 60.0)
	var seconds := total_seconds % 60

	return '%02d:%02d:%02d' % [hours, minutes, seconds]


func on_resume_pressed() -> void:
	get_tree().paused = false
	AudioSettings.set_pause_low_pass(false)
	visible = false


func on_settings_pressed() -> void:
	settings_requested.emit()


func on_save_pressed() -> void:
	save_requested.emit()


func on_quit_pressed() -> void:
	print('Quit requested')
	quit_requested.emit()


func on_quit_confirmed() -> void:
	get_tree().paused = false
	AudioSettings.set_pause_low_pass(false)
	GameManager.change_scene(TITLE_SCREEN)
