extends CharacterBody3D

signal current_speed(speed: float)

@export var speed: float = 7.5
@export var normal_speed: float = 7.5
@export var ground_acceleration: float = 5.0
@export var ground_friction: float = 14.0
@export var air_acceleration: float = 3.0
@export var air_friction: float = 0.5
@export var min_jump_velocity: float = 5.0
@export var max_jump_velocity: float = 35.0
@export var max_wall_speed: float = 12.0
@export var wall_speed_acceleration: float = 4.0
@export var max_corridor_speed: float = 20.0
@export var corridor_speed_acceleration: float = 3.0
@export var wall_head_angle: float = 15.0
@export var max_slope_speed: float = 17.0
@export var slope_speed_acceleration: float = 20.0
@export var wall_jump_up_force: float = 6.0
@export var wall_jump_push_force: float = 10.0
@export var wall_drift: float = -0.5
@export var mouse_sensitiviy: float = 0.005
@export var base_fov: float = 75.0
@export var max_fov: float = 100.0
@export var fov_lerp_speed: float = 10.0
@export var speed_for_max_fov: float = 20.0
@export var min_wall_angle: float = 80
@export var max_wall_angle: float = 100
@export var min_slope_angle: float = 5
@export var max_slope_angle: float = 80

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var wall_raycast_left: RayCast3D = $WallRaycastLeft
@onready var wall_raycast_right: RayCast3D = $WallRaycastRight
@onready var slope_raycast: RayCast3D = $SlopeRaycast
@onready var weapon_manager: Node3D = $Head/WeaponManager

var touching_wall: bool = false
var in_corridor: bool = false
var touching_slope:bool = false
var jump_velocity: float
var active_item: Equipable

func _ready() -> void:
	if weapon_manager.get_child_count() > 0:
		equip_item(0)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitiviy)
		head.rotate_x(-event.relative.y * mouse_sensitiviy)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _unhandled_input(event: InputEvent) -> void:
	if not active_item:
		return

	if event.is_action_pressed("equip_primary"):
		equip_item(0)
	elif event.is_action_pressed("equip_secondary"):
		equip_item(1)

	if event.is_action_pressed("fire_primary"):
		active_item.fire()

func _physics_process(delta: float) -> void:
	movement(delta)

func movement(delta: float) -> void:
	var active_acceleration: float
	var active_friction: float

	check_wall_raycast()
	check_slope_raycast()

	if is_on_floor():
		active_acceleration = ground_acceleration
		active_friction = ground_friction
	else:
		active_acceleration = air_acceleration
		active_friction = air_friction

	if not is_on_floor():
		if touching_wall:
			velocity.y = move_toward(velocity.y, wall_drift, 20.0 * delta)
		else:
			velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump"):
		if touching_wall:
			wall_jump()
		elif is_on_floor():
			jump()

	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	var target_speed := normal_speed
	var current_accel := wall_speed_acceleration

	if touching_slope:
		target_speed = max_slope_speed
		current_accel = slope_speed_acceleration
	elif touching_wall:
		target_speed = max_wall_speed
		current_accel = wall_speed_acceleration
	elif in_corridor:
		target_speed = max_corridor_speed
		current_accel = corridor_speed_acceleration
	elif is_on_floor():
		target_speed = normal_speed
		current_accel = wall_speed_acceleration

	speed = move_toward(speed, target_speed, current_accel * delta)

	if is_on_floor():
		var horizontal_vel = Vector3(velocity.x, 0, velocity.z)
		var speed_len = horizontal_vel.length()
		
		if speed_len > 0.01:
			if direction != Vector3.ZERO:
				var forward_vel = direction * horizontal_vel.dot(direction)
				var sideways_vel = horizontal_vel - forward_vel
				
				var sideways_speed = sideways_vel.length()
				if sideways_speed > 0.01:
					var drop = sideways_speed * active_friction * delta
					var new_sideways_speed = max(0.0, sideways_speed - drop)
					sideways_vel = sideways_vel.normalized() * new_sideways_speed
				
				velocity.x = forward_vel.x + sideways_vel.x
				velocity.z = forward_vel.z + sideways_vel.z
			else:
				var drop = speed_len * active_friction * delta
				var new_speed = max(0.0, speed_len - drop)
				velocity.x = (velocity.x / speed_len) * new_speed
				velocity.z = (velocity.z / speed_len) * new_speed
		else:
			velocity.x = 0.0
			velocity.z = 0.0

	if direction != Vector3.ZERO:
		var current_speed_in_dir = velocity.dot(direction)
		var add_speed = speed - current_speed_in_dir
		if add_speed > 0:
			var accel_amount = active_acceleration * speed * delta
			accel_amount = min(accel_amount, add_speed)
			velocity += direction * accel_amount

	if touching_wall and not is_on_floor():
		var horiz_vel = Vector3(velocity.x, 0, velocity.z)
		if horiz_vel.length() > speed:
			horiz_vel = horiz_vel.normalized() * speed
			velocity.x = horiz_vel.x
			velocity.z = horiz_vel.z
	
	var actual_speed = velocity.length()
	jump_velocity = clamp(actual_speed * 0.5, min_jump_velocity, max_jump_velocity)
	emit_signal("current_speed", actual_speed)

	handle_head_rotation(delta)
	update_fov(delta)
	move_and_slide()

func jump():
	velocity.y = jump_velocity

func wall_jump() -> void:
	var active_raycast: RayCast3D = null
	
	if wall_raycast_left.is_colliding():
		active_raycast = wall_raycast_left
	elif wall_raycast_right.is_colliding():
		active_raycast = wall_raycast_right
		
	if active_raycast == null:
		return

	var wall_normal = active_raycast.get_collision_normal()
	
	velocity.y = wall_jump_up_force
	
	velocity += wall_normal * wall_jump_push_force	
	
	speed = velocity.length()

func check_wall_raycast() -> void:
	touching_wall = false
	in_corridor = false

	var left_wall = is_wall(wall_raycast_left)
	var right_wall = is_wall(wall_raycast_right)

	if left_wall and right_wall:
		in_corridor = true
	elif left_wall or right_wall:
		touching_wall = true	

func is_wall(raycast: RayCast3D) -> bool:
	if !raycast.is_colliding():
		return false
	
	var normal = raycast.get_collision_normal()
	var angle = rad_to_deg(normal.angle_to(Vector3.UP))

	return angle > min_wall_angle and angle < max_wall_angle

func check_slope_raycast() -> void:
	touching_slope = false

	if is_slope(slope_raycast):
		touching_slope = true

func is_slope(raycast: RayCast3D) -> bool:
	if !raycast.is_colliding():
		return false

	var normal = raycast.get_collision_normal()
	var angle = rad_to_deg(normal.angle_to(Vector3.UP))

	return angle > min_slope_angle and angle < max_slope_angle

func handle_head_rotation(delta: float) -> void:
	var target_tilt: float = 0.0

	if touching_wall:
		if wall_raycast_left.is_colliding() and wall_raycast_right.is_colliding():
			target_tilt = 0.0
		elif wall_raycast_left.is_colliding():
			target_tilt = -wall_head_angle
		elif wall_raycast_right.is_colliding():
			target_tilt = wall_head_angle
		else:
			target_tilt = 0.0

	var target_tilt_rad = deg_to_rad(target_tilt)

	head.rotation.z = lerp(head.rotation.z, target_tilt_rad, 8.0 * delta)


func equip_item(index: int) -> void:
	if index >= weapon_manager.get_child_count():
		return
		
	if active_item:
		active_item.unequip()
		
	active_item = weapon_manager.get_child(index)
	active_item.equip()

func update_fov(delta: float) -> void:
	var horizontal_speed = Vector3(velocity.x, 0, velocity.z).length()

	var target_fov = base_fov + horizontal_speed * 0.8
	target_fov = clamp(target_fov, base_fov, max_fov)

	camera.fov = lerp(camera.fov, target_fov, fov_lerp_speed * delta)	
