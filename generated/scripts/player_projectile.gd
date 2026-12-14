class_name PlayerProjectile
extends CharacterBody3D

@export var speed: float = 24.0
@export var lifetime: float = 2.0

var damage: int = 0
var direction: Vector3 = Vector3.ZERO
var source: Node3D
var _remaining_lifetime: float


func initialize(
	start_position: Vector3,
	travel_direction: Vector3,
	damage_amount: int,
	source_node: Node3D
) -> void:
	global_position = start_position
	direction = Vector3(travel_direction.x, 0.0, travel_direction.z).normalized()
	damage = damage_amount
	source = source_node
	_remaining_lifetime = lifetime


func _physics_process(delta: float) -> void:
	_remaining_lifetime -= delta
	if _remaining_lifetime <= 0.0:
		queue_free()
		return

	var collision := move_and_collide(direction * speed * delta)
	if collision == null:
		return
	var target := collision.get_collider()
	if target != source and target.has_method("take_damage"):
		target.call("take_damage", damage)
	queue_free()
