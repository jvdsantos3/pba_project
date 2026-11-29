




@tool
extends Node

func _ready() -> void :
	const DebugNodeGroup: PackedScene = preload("res://addons/discord-rpc-gd/nodes/Debug.tscn")
	add_child(DebugNodeGroup.instantiate())
