extends CharacterBody2D

signal lives_changed(current_lives: int, maximum_lives: int)
signal lives_depleted

@export var speed := 250.0
@export var jump_velocity := -600.0
@export var gravity := 1500.0
@export var jump_cut := 5.0

@export var max_lives := 5
@export var shotgun_ammo := 2
@export var shotgun_range := 900.0
@export var shotgun_blast := 900.0
@export var shotgun_horizontal_bias := 1.0
@export var grapple_range := 1000.0
@export var grapple_pull_speed := 500.0
@export var grapple_swing_acceleration := 1000.0
@export var grapple_damping := 0.995

var lives := 5
var ammo := 2
var grapple_point := Vector2.ZERO
var grapple_attached := false


func _ready() -> void:
	add_to_group('player')
	lives = max_lives
	ammo = shotgun_ammo


func _physics_process(delta: float) -> void:
	'''Handles player movement'''

	if not is_on_floor():
		var gravity_scale := 1.0
		if velocity.y < 0.0 and not Input.is_action_pressed('jump'):
			gravity_scale = jump_cut
		velocity.y += gravity * gravity_scale * delta

	if grapple_attached and Input.is_action_pressed('grapple'):
		_apply_grapple_controls(delta)
	else:
		grapple_attached = false
		var direction := Input.get_axis('move_left', 'move_right')
		if direction != 0.0:
			velocity.x = move_toward(velocity.x, direction * speed, 1600.0 * delta)
		else:
			var friction := 3200.0
			if is_on_floor():
				friction = 6000.0
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)

		if Input.is_action_just_pressed('jump') and is_on_floor():
			velocity.y = jump_velocity

	move_and_slide()

	if is_on_floor():
		ammo = shotgun_ammo

	if Input.is_action_just_pressed('fire_shotgun'):
		_fire_shotgun()

	if Input.is_action_just_pressed('grapple'):
		_fire_grapple()


func _aim_direction() -> Vector2:
	var mouse_direction := get_global_mouse_position() - global_position
	if mouse_direction.length_squared() < 0.001:
		return Vector2.RIGHT
	return mouse_direction.normalized()


func _fire_shotgun() -> void:
	if ammo <= 0:
		return

	ammo -= 1
	var aim := _aim_direction()
	var query := PhysicsRayQueryParameters2D.create(
		global_position,
		global_position + aim * shotgun_range,
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)

	if not is_on_floor():
		var blast_direction := Vector2(-aim.x, -aim.y).normalized()
		velocity += blast_direction * shotgun_blast

	if not hit.is_empty():
		var collider: Object = hit.get('collider')
		if collider != null and collider.has_method('take_shotgun_hit'):
			collider.call('take_shotgun_hit', global_position, aim)


func _fire_grapple() -> void:
	grapple_attached = false
	var aim := _aim_direction()
	var query := PhysicsRayQueryParameters2D.create(
		global_position,
		global_position + aim * grapple_range,
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		return

	grapple_point = hit['position']
	grapple_attached = true


func _apply_grapple_controls(delta: float) -> void:
	var rope := global_position - grapple_point
	var distance := maxf(rope.length(), 1.0)
	var rope_direction := rope / distance
	var tangent := Vector2(-rope_direction.y, rope_direction.x)

	var swing_input := Input.get_axis('move_left', 'move_right')
	velocity += tangent * swing_input * grapple_swing_acceleration * delta

	var pull_input := Input.get_axis('jump', 'repel')
	velocity += -rope_direction * pull_input * grapple_pull_speed * delta

	velocity *= grapple_damping
	move_and_slide()

	var new_rope := global_position - grapple_point
	if new_rope.length_squared() > 0.001:
		var normal := new_rope.normalized()
		velocity -= normal * velocity.dot(normal)


func lose_life() -> void:
	if lives <= 0:
		return

	lives -= 1
	lives_changed.emit(lives, max_lives)

	if lives == 0:
		lives_depleted.emit()
	else:
		respawn()


func restore_life(amount: int) -> void:
	lives = clampi(lives + amount, 0, 5)
	lives_changed.emit(lives, max_lives)


func respawn() -> void:
	var checkpoint := get_tree().get_first_node_in_group('checkpoint')
	if checkpoint != null and checkpoint is Node2D:
		global_position = checkpoint.global_position
	velocity = Vector2.ZERO
	grapple_attached = false
	ammo = shotgun_ammo
