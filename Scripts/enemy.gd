extends CharacterBody3D

@export var health: int = 100
@export var knockback_friction: float = 10.0

var knockback_velocity: Vector3 = Vector3.ZERO
var movement_velocity: Vector3 = Vector3.ZERO

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		movement_velocity += get_gravity() * delta
	else:
		movement_velocity.y = 0

	knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)

	velocity = movement_velocity + knockback_velocity

func take_damage(damage: int) -> void:
	health -= damage
	if health <= 0:
		queue_free()

func take_knockback(force: Vector3) -> void:
	velocity = force
