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
@export var grapple_duration := 0.5
@export var grapple_color := Color(1.0, 0.55, 0.1)
@export var grapple_indicator_rad := 5.0
@export var grapple_indicator_off := Vector2(24.0, -22.0)
@export var footstep_interval := 0.25

@onready var jump_sfx: AudioStreamPlayer2D = $sfx/jump
@onready var footstep_sfx: AudioStreamPlayer2D = $sfx/footsteps
@onready var grapple_sfx: AudioStreamPlayer2D = $sfx/grapple_fire
@onready var shotgun_sfx: AudioStreamPlayer2D = $sfx/shotgun_fire
@onready var shotgun: Node2D = $shotgun
@onready var interact_range: Area2D = $interact_range

var lives := 5
var ammo := 2
var grapple_point := Vector2.ZERO
var grapple_attached := false
var grapple_enemy: CharacterBody2D
var grapple_durability = 0.5
var footstep_timer := 0.0
var shotgun_bullet_time := 0.0
var shotgun_bullet_start := Vector2.ZERO
var shotgun_bullet_end := Vector2.ZERO
var nearby_interactables: Array[Area2D] = []


func _ready() -> void:
	add_to_group('player')
	lives = max_lives
	ammo = shotgun_ammo
	grapple_durability = grapple_duration

	interact_range.area_entered.connect(_on_interact_range_entered)
	interact_range.area_exited.connect(_on_interact_range_exited)


func _physics_process(delta: float) -> void:
	'''Handles player movement'''

	if Input.is_action_just_pressed('jump') and is_on_floor():
		jump_sfx.play()

	if not is_on_floor():
		var gravity_scale := 1.0
		if velocity.y < 0.0 and not Input.is_action_pressed('jump'):
			gravity_scale = jump_cut
		velocity.y += gravity * gravity_scale * delta

	if grapple_attached and Input.is_action_pressed('grapple'):
		if is_instance_valid(grapple_enemy) or grapple_durability > 0.0 or is_on_floor():
			_grapple_controls(delta)
	else:
		grapple_attached = false
		grapple_enemy = null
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
	shotgun_bullet_time = maxf(shotgun_bullet_time - delta, 0.0)
	queue_redraw()
	_update_footsteps(delta)
	shotgun.rotation = _aim_direction().angle()
	shotgun.scale.y = -1.0 if _aim_direction().x < 0.0 else 1.0

	if is_on_floor():
		ammo = shotgun_ammo
		grapple_durability = grapple_duration

	$shotgun.visible = has_tool('shotgun')
	if Input.is_action_just_pressed('fire_shotgun') and has_tool('shotgun'):
		_fire_shotgun()

	if Input.is_action_just_pressed('grapple') and has_tool('grapple'):
		_fire_grapple()

	if Input.is_action_just_pressed('interact'):
		_try_interact()


func _on_interact_range_entered(area: Area2D) -> void:
	if area.has_method('interact') and not nearby_interactables.has(area):
		nearby_interactables.append(area)


func _on_interact_range_exited(area: Area2D) -> void:
	nearby_interactables.erase(area)


func _try_interact() -> void:
	var closest: Area2D = null
	var closest_distance := INF

	for interactable in nearby_interactables:
		if not is_instance_valid(interactable):
			continue

		var distance := global_position.distance_squared_to(interactable.global_position)
		if distance < closest_distance:
			closest = interactable
			closest_distance = distance

	if closest != null:
		closest.interact(self)


func _aim_direction() -> Vector2:
	var mouse_direction := get_global_mouse_position() - global_position
	if mouse_direction.length_squared() < 0.001:
		return Vector2.RIGHT
	return mouse_direction.normalized()


func _fire_shotgun() -> void:
	if ammo <= 0:
		return

	ammo -= 1
	shotgun_sfx.play()
	var aim := _aim_direction()
	var query := PhysicsRayQueryParameters2D.create(
		global_position,
		global_position + aim * shotgun_range,
	)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	shotgun_bullet_start = Vector2(global_position.x, global_position.y + 4.0)
	shotgun_bullet_end = hit.get('position', global_position + aim * shotgun_range)
	shotgun_bullet_time = 0.33

	if not is_on_floor():
		var blast_direction := Vector2(-aim.x, -aim.y).normalized()
		velocity += blast_direction * shotgun_blast

	if not hit.is_empty():
		var collider: Object = hit.get('collider')
		if collider != null and collider.has_method('take_shotgun_hit'):
			collider.call('take_shotgun_hit', global_position, aim)


func _fire_grapple() -> void:
	grapple_attached = false
	grapple_enemy = null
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
	if grapple_durability > 0.0:
		grapple_sfx.play()


func _grapple_controls(delta) -> void:
	if is_instance_valid(grapple_enemy):
		var direction_to_player := (global_position - grapple_enemy.global_position).normalized()
		grapple_enemy.velocity = direction_to_player * grapple_pull_speed
		return

	var direction_to_hook := grapple_point - global_position
	if direction_to_hook.length_squared() < 1.0:
		return

	velocity = direction_to_hook.normalized() * grapple_pull_speed
	grapple_durability = maxf(grapple_durability - delta, 0.0)


func _draw() -> void:
	var grapple_in_use := (
		grapple_attached and Input.is_action_pressed('grapple') and grapple_durability != 0.0
	)

	if shotgun_bullet_time > 0.0:
		var fade := shotgun_bullet_time / 0.33
		var line_color := Color(0.786, 0.552, 0.0, fade)
		draw_line(
			to_local(shotgun_bullet_start),
			to_local(shotgun_bullet_end),
			line_color,
			4.0,
			true,
		)

	if not grapple_in_use:
		return

	draw_line(Vector2.ZERO, to_local(grapple_point), grapple_color, 1.5, true)
	draw_arc(
		grapple_indicator_off,
		grapple_indicator_rad,
		0.0,
		TAU,
		32,
		Color(0.25, 0.25, 0.25, 0.8),
		1.5,
		true,
	)

	var durability_ratio := clampf(grapple_durability / grapple_duration, 0.0, 1.0)
	draw_arc(
		grapple_indicator_off,
		grapple_indicator_rad,
		-PI / 2.0,
		-PI / 2.0 + TAU * durability_ratio,
		32,
		grapple_color,
		1.5,
		true,
	)


func _update_footsteps(delta: float) -> void:
	var is_walking := is_on_floor() and absf(velocity.x) > 10.0

	if not is_walking:
		footstep_timer = 0.0
		return

	footstep_timer -= delta
	if footstep_timer <= 0.0:
		footstep_sfx.pitch_scale = randf_range(0.9, 0.85)
		footstep_sfx.play()
		footstep_timer = footstep_interval


func has_tool(tool_id: String) -> bool:
	var gameplay := get_parent()
	return gameplay.tools.has(tool_id)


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
