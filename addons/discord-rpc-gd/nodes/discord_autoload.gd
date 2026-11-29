





extends Node

@onready var discord_rpc: Object = Engine.get_singleton("DiscordRPC")

func _ready() -> void :
	pass

func _process(_delta) -> void :
	discord_rpc.run_callbacks()
