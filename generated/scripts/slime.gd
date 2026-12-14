class_name Slime
extends CharacterBody3D

signal health_changed(current_health: int, maximum_health: int)
signal mode_changed(mode_name: String)
signal respawned

enum Mode { PATROL, CHASE }

@export var player_path: NodePath
@export var max_health: int = 100
@export var attack_damage: int = 20
@export var attack_interval: float = 1.0
@export var attack_range: float = 1.5
@export var detection_radius: float = 8.0
@export var disengage_radius: float = 12.0
@export var patrol_radius: float = 4.0
@export var patrol_speed: float = 1.8
@export var chase_speed: float = 2.8
@export var respawn_delay: float = 3.0
@export var bounce_height: float = 0.45
@export var bounce_frequency: float = 3.5

var health: int
var mode: Mode = Mode.PATROL
var spawn_position: Vector3
var is_dead: bool = false
var _player: Node3D
var _patrol_target: Vector3
var _attack_elapsed: float = 0.0
var _bounce_phase: float = 0.0
var _visual_rest_height: float
var _gravity: float = 18.0
var _saved_collision_layer: int
var _saved_collision_mask: int
var _random := RandomNumberGenerator.new()

@onready var _visual: Node3D = $Visual
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	spawn_position = global_position
	health = max_health
	_saved_collision_layer = collision_layer
	_saved_collision_mask = collision_mask
	_visual_rest_height = _visual.position.y
	_random.randomize()
	_player = get_node_or_null(player_path) as Node3D
	if _player == null:
		push_error("Slime requires a valid player_path.")
		set_physics_process(false)
		return
	_choose_patrol_target()
	health_changed.emit(health, max_health)


func _physics_process(delta: float) -> void:
	if is_dead or not is_instance_valid(_player):
		return

	var to_player := _horizontal_vector(_player.global_position - global_position)
	var distance_to_player := to_player.length()
	if mode == Mode.PATROL and distance_to_player <= detection_radius:
		_set_mode(Mode.CHASE)
	elif mode == Mode.CHASE and distance_to_player >= disengage_radius:
		_set_mode(Mode.PATROL)
		_patrol_target = spawn_position

	var move_direction := Vector3.ZERO
	var move_speed := 0.0
	if mode == Mode.CHASE:
		if distance_to_player <= attack_range:
			_attack_elapsed += delta
			if _attack_elapsed >= attack_interval:
				_attack_elapsed = 0.0
				if _player.has_method("take_damage"):
					_player.call("take_damage", attack_damage)
		else:
			_attack_elapsed = 0.0
			move_direction = to_player.normalized()
			move_speed = chase_speed
	else:
		var distance_to_target := _horizontal_vector(_patrol_target - global_position).length()
		if distance_to_target <= 0.35:
			if _horizontal_vector(spawn_position - global_position).length() > patrol_radius:
				_patrol_target = spawn_position
			else:
				_choose_patrol_target()
			distance_to_target = _horizontal_vector(_patrol_target - global_position).length()
		if distance_to_target > 0.05:
			move_direction = _horizontal_vector(_patrol_target - global_position).normalized()
			move_speed = patrol_speed

	velocity.x = move_direction.x * move_speed
	velocity.z = move_direction.z * move_speed
	if move_direction.length_squared() > 0.0:
		look_at(global_position + move_direction, Vector3.UP)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()
	_animate_bounce(delta)


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health == 0:
		_respawn_after_delay()


func get_mode_name() -> String:
	return "追跡" if mode == Mode.CHASE else "巡回"


func _set_mode(next_mode: Mode) -> void:
	if mode == next_mode:
		return
	mode = next_mode
	_attack_elapsed = 0.0
	mode_changed.emit(get_mode_name())


func _choose_patrol_target() -> void:
	var angle := _random.randf_range(0.0, TAU)
	var radius := _random.randf_range(1.0, patrol_radius)
	_patrol_target = spawn_position + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


func _animate_bounce(delta: float) -> void:
	if Vector2(velocity.x, velocity.z).length() < 0.1:
		_bounce_phase = 0.0
		_visual.position.y = _visual_rest_height
		return
	_bounce_phase += delta * bounce_frequency * TAU
	_visual.position.y = _visual_rest_height + absf(sin(_bounce_phase)) * bounce_height


func _respawn_after_delay() -> void:
	is_dead = true
	velocity = Vector3.ZERO
	visible = false
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	_collision_shape.set_deferred("disabled", true)
	await get_tree().create_timer(respawn_delay).timeout
	if not is_inside_tree():
		return
	global_position = spawn_position
	health = max_health
	is_dead = false
	mode = Mode.PATROL
	_attack_elapsed = 0.0
	_choose_patrol_target()
	visible = true
	set_deferred("collision_layer", _saved_collision_layer)
	set_deferred("collision_mask", _saved_collision_mask)
	_collision_shape.set_deferred("disabled", false)
	health_changed.emit(health, max_health)
	mode_changed.emit(get_mode_name())
	respawned.emit()


func _horizontal_vector(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
