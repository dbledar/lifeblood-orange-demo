extends Node

var player: AudioStreamPlayer


func _ready() -> void:
	'''Makes it so that menu music plays across all menu scenes'''
	player = AudioStreamPlayer.new()
	player.stream = load('res://assets/sound/mus_menu.ogg')
	player.bus = &'Music'
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	play()


func play() -> void:
	if player != null and not player.playing:
		player.play()


func stop() -> void:
	if player != null and player.playing:
		player.stop()
