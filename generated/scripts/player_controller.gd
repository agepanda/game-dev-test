extends CharacterBody3D

signal health_changed(current_health: int, maximum_health: int)
signal respawn_started
signal respawned

@export var max_health: int = 100
@export var movement_speed: float = 6.0
@export var attack_damage: int = 25
@export var attack_cooldown: float = 0.75
@export var respawn_delay: float = 3.0
@export var projectile_scene: PackedScene

var health: int
var spawn_position: Vector3
var is_dead: bool = false
var _attack_cooldown_remaining: float = 0.0
var _gravity: float = 18.0
var _saved_collision_layer: int
var _saved_collision_mask: int

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	spawn_position = global_position
	health = max_health
	_saved_collision_layer = collision_layer
	_saved_collision_mask = collision_mask
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_attack_cooldown_remaining = maxf(0.0, _attack_cooldown_remaining - delta)
	var input_x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
		- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var input_z := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
		- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var move_direction := Vector3(input_x, 0.0, input_z)
	if move_direction.length_squared() > 1.0:
		move_direction = move_direction.normalized()

	velocity.x = move_direction.x * movement_speed
	velocity.z = move_direction.z * movement_speed
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()
	_aim_at_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if (
		is_dead
		or not event is InputEventMouseButton
		or event.button_index != MOUSE_BUTTON_LEFT
		or not event.pressed
	):
		return
	var target: Variant = _mouse_ground_position()
	if target != null:
		fire_at_world_position(target)


func aim_at_world_position(target: Vector3) -> void:
	var flat_target := Vector3(target.x, global_position.y, target.z)
	if _horizontal_vector(flat_target - global_position).length_squared() < 0.01:
		return
	look_at(flat_target, Vector3.UP)


func fire_at_world_position(target: Vector3) -> bool:
	if is_dead or _attack_cooldown_remaining > 0.0:
		return false
	if projectile_scene == null:
		push_error("Player requires a projectile_scene.")
		return false

	var direction := _horizontal_vector(target - global_position)
	if direction.length_squared() < 0.01:
		return false
	direction = direction.normalized()
	aim_at_world_position(target)

	var projectile: Node = projectile_scene.instantiate()
	if not projectile.has_method("initialize"):
		push_error("projectile_scene must provide initialize().")
		return false
	get_parent().add_child(projectile)
	projectile.call(
		"initialize",
		global_position + Vector3(0.0, 0.9, 0.0) + direction * 0.65,
		direction,
		attack_damage,
		self
	)
	_attack_cooldown_remaining = attack_cooldown
	return true


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health == 0:
		_respawn_after_delay()


func _aim_at_mouse() -> void:
	var target: Variant = _mouse_ground_position()
	if target != null:
		aim_at_world_position(target)


func _mouse_ground_position() -> Variant:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var mouse_position := get_viewport().get_mouse_position()
	var ray_origin := camera.project_ray_origin(mouse_position)
	var ray_direction := camera.project_ray_normal(mouse_position)
	if absf(ray_direction.y) < 0.001:
		return null
	var distance := -ray_origin.y / ray_direction.y
	if distance < 0.0:
		return null
	return ray_origin + ray_direction * distance


func _respawn_after_delay() -> void:
	is_dead = true
	velocity = Vector3.ZERO
	visible = false
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	_collision_shape.set_deferred("disabled", true)
	respawn_started.emit()
	await get_tree().create_timer(respawn_delay).timeout
	if not is_inside_tree():
		return
	global_position = spawn_position
	health = max_health
	is_dead = false
	visible = true
	set_deferred("collision_layer", _saved_collision_layer)
	set_deferred("collision_mask", _saved_collision_mask)
	_collision_shape.set_deferred("disabled", false)
	health_changed.emit(health, max_health)
	respawned.emit()


func _horizontal_vector(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
