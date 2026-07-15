extends Node3D
class_name Equipable

signal ammo_changed(current_ammo: int, max_ammo: int)
signal action_finished

@export var item_name: String = "Equipable Item"
@export var is_automatic: bool = false

var player: CharacterBody3D

func _ready() -> void:
	if owner is CharacterBody3D:
		player = owner

func equip() -> void:
	show()
	set_process(true)
	set_physics_process(true)
	print(item_name, " equipped.")

func unequip() -> void:
	hide()
	set_process(false)
	set_physics_process(false)
	print(item_name, " unequipped.")

func fire() -> void:
	pass

func secondary_fire() -> void:
	pass
