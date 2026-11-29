@tool
extends EditorPlugin



const AUTOLOAD: = "Duckpanel"
const SCRIPT: = "res://addons/duckpanel/duckpanel.gd"


func _enter_tree() -> void :
	add_autoload_singleton(AUTOLOAD, SCRIPT)


func _exit_tree() -> void :
	remove_autoload_singleton(AUTOLOAD)
