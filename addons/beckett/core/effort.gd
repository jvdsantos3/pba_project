@tool
extends RefCounted
class_name BeckettEffort

















const MAX_LEVEL: = 6
const DEFAULT_LEVEL: = 6


const LEVELS: = {
	1: {"name": "Inspect", "tag": "Read-only recon"}, 
	2: {"name": "Author", "tag": "Edit and build"}, 
	3: {"name": "Run", "tag": "Dev loop"}, 
	4: {"name": "See", "tag": "AI sees the running game"}, 
	5: {"name": "Drive", "tag": "AI drives and verifies"}, 
	6: {"name": "Max", "tag": "Orchestrate and ship"}, 
}





const _DELTA: = {

	1: [

		"get_scene_tree", "get_godot_version", "describe_class", "describe_object", 
		"find_classes", "find_methods", 

		"read_script", "read_file", "list_dir", "search_files", "get_project_setting", 

		"get_project_statistics", "list_skills", "load_skill", 


		"doctor", 



		"help", 
	], 

	2: [

		"set_property", "call_method", 

		"create_node", "delete_node", "duplicate_node", "instance_scene", "move_node", 
		"open_scene", "rename_node", "reparent_node", "save_scene", 

		"attach_script", "script_patch", "validate_script", "write_script", 

		"build_csharp", 

		"create_resource", "set_resource", 

		"connect_signal", "disconnect_signal", "list_signals", 

		"write_file", "set_project_setting", 

		"apply_template", 

		"batch_execute", 
	], 


	3: [
		"play_scene", "stop_scene", "get_play_state", "wait_until", "logs_read", 
	], 





	4: [
		"get_remote_tree", "find_nodes", "wait_for_node", "screenshot", 
		"monitor_properties", "get_performance_monitors", "game_logs", 
		"runtime_get_property", 

		"ui_snapshot", 



		"render_probe", "set_debug_draw", 
	], 




	5: [

		"runtime_call", "runtime_set_property", 
		"simulate_input", "click_button_by_text", "click_control", 
		"click_node3d", "click_world", "scroll", "drag", 
		"get_control_rect", "find_ui_elements", 

		"type_text", 

		"ui_do", "ui_audit", 
		"record_input", "replay_input", 

		"time_control", 


		"reload_shader", 

		"assert_node_state", "assert_screen_text", "assert_scene", "compare_screenshots", 
		"test_run", 

		"playtest", 

		"animation_manage", 

		"scatter_nodes", 
	], 

	6: [

		"export_project", "list_export_presets", "job_status", 

		"asset_lib_search", "asset_lib_info", "asset_lib_install", 

		"detect_circular_dependencies", "find_unused_resources", 
	], 
}




static func tier_of(tool_name: String) -> int:
	for lvl in range(1, MAX_LEVEL + 1):
		if tool_name in _DELTA[lvl]:
			return lvl
	return 1



static func allows(tool_name: String, level: int) -> bool:
	return tier_of(tool_name) <= level




static func adds_at(level: int) -> Array:
	return _DELTA.get(level, [])



static func clamp_level(level: int) -> int:
	return clampi(level, 1, MAX_LEVEL)
