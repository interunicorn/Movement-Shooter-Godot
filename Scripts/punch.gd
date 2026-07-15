extends Equipable

@export var base_damage: float = 5.0
@export var max_damage: float = 50.0
@export var punch_force: float = 8.0
@export var upward_force: float = 0.2
@export var cooldown_time: float = 0.6
@export var active_hitbox_duration: float = 0.15

@onready var strike_zone: Area3D = $StrikeZone
@onready var strike_zone_collision: CollisionShape3D = $StrikeZone/CollisionShape3D

var can_punch: bool = true
var hit_targets: Array[Node3D] = []

func _ready() -> void:
	super()
	strike_zone_collision.disabled = true

func fire() -> void:
	if not can_punch:
		return

	can_punch = false
	hit_targets.clear()
	strike_zone_collision.disabled = false

	await get_tree().create_timer(active_hitbox_duration).timeout
	
	strike_zone_collision.disabled = true

	var remaining_cooldown = cooldown_time - active_hitbox_duration
	if remaining_cooldown > 0:
		await get_tree().create_timer(remaining_cooldown).timeout
		
	can_punch = true

func apply_knockback(target) -> void:
	var launch_dir = (-player.head.global_transform.basis.z).normalized()
	launch_dir.y = upward_force
	launch_dir = launch_dir.normalized()

	var launch_force = punch_force + (player.velocity.length())
	var final_knockback = launch_dir * launch_force

	print("knockback dealt")
	target.take_knockback(final_knockback)

func deal_damage(target) -> void:
	var speed = player.velocity.length() if player else 0.0
	var total_damage: float = clamp(base_damage * (speed * 0.5), base_damage, max_damage)
	
	target.take_damage(total_damage)

func _on_strike_zone_body_entered(body: Node3D) -> void:
	if strike_zone_collision.disabled or body == player:
		return

	if body.is_in_group("enemy") and body.has_method("take_damage") and not body in hit_targets:
		hit_targets.append(body)
		deal_damage(body)
		apply_knockback(body)
