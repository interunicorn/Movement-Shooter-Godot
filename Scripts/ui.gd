extends Control

@onready var speed_label: Label = $VBoxContainer/SpeedLabel
@onready var fps_label: Label = $VBoxContainer/FpsLabel
@export var player_path: NodePath

func _ready() -> void:
	var player = get_node(player_path)
	#player.dash_cooldown_changed.connect(on_cooldown_changed)
	player.current_speed.connect(current_speed)

func _process(_delta: float) -> void:
	fps_label.text = "FPS: " + str(Engine.get_frames_per_second())

func current_speed(speed: float) -> void:
	speed_label.text = "Speed: %.2f" % speed
