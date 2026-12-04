extends CharacterBody2D

@export var speed := 250.0
@export var jump_velocity := -600.0
@export var gravity := 1500.0
@export var jump_cut := 5.0


func _ready() -> void:
	add_to_group('player')


func _physics_process(delta: float) -> void:
	'''Handles player movement'''
	if not is_on_floor():
		var rising := velocity.y < 0.0
		var holding_jump := Input.is_action_pressed('jump')

		var gravity_scale := 1.0
		if rising and not holding_jump:
			gravity_scale = jump_cut

		velocity.y += gravity * gravity_scale * delta

	var direction := Input.get_axis('move_left', 'move_right')
	velocity.x = direction * speed

	if Input.is_action_just_pressed('jump') and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()
