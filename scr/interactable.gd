extends Area2D

@export_enum('Note', 'Tool') var interaction_type := 'Note'

@export var note_title := 'Note'
@export_multiline var note_contents := 'Write the note here.'

@export var tool_id := 'grapple'
@export var tool_name := 'Grapple'
@export_multiline var tool_instructions := 'Use RMB to pull yourself to a surface for a short time.'

@export var float_height := 6.0
@export var float_duration := 1.0

@onready var prompt: Label = get_parent().get_node('prompt')

var base_y: float


func _ready() -> void:
	prompt.text = 'Space'
	prompt.visible = false

	base_y = get_parent().position.y
	_start_float()

	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _on_area_entered(area: Area2D) -> void:
	var player := area.get_parent()

	if player != null and player.is_in_group('player'):
		prompt.visible = true


func _on_area_exited(area: Area2D) -> void:
	var player := area.get_parent()

	if player != null and player.is_in_group('player'):
		prompt.visible = false


func _pick_up_tool(gameplay: Node) -> void:
	var added: bool = gameplay.add_tool(tool_id)

	if not added:
		gameplay.show_interact_dialog('Already collected', 'You already have %s.' % tool_name)
		return

	gameplay.show_interact_dialog('Tool acquired: %s' % tool_name, tool_instructions)
	get_parent().visible = false
	gameplay.save_game()
	queue_free()


func _show_note(gameplay: Node) -> void:
	gameplay.show_interact_dialog(note_title, note_contents)


func _start_float() -> void:
	var tween := create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		self.get_parent(),
		'global_position:y',
		base_y - float_height,
		float_duration,
	)
	tween.tween_property(self.get_parent(), 'global_position:y', base_y, float_duration)


func interact(actor: Node) -> void:
	var gameplay := actor.get_parent()

	if interaction_type == 'Note':
		_show_note(gameplay)
	elif interaction_type == 'Tool':
		_pick_up_tool(gameplay)
