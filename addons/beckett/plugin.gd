@tool
extends EditorPlugin





const MCPServerScript: = preload("res://addons/beckett/core/mcp_server.gd")
const PanelScript: = preload("res://addons/beckett/panel/panel.gd")
const MCPClientConfig: = preload("res://addons/beckett/core/client_config.gd")
const ExportFilterScript: = preload("res://addons/beckett/core/export_filter.gd")

const RUNTIME_AUTOLOAD: = "BeckettRuntime"



const RUNTIME_SCRIPT: = "res://addons/beckett/runtime/beckett_autoload.gd"

const LEGACY_RUNTIME_SCRIPT: = "res://addons/beckett/runtime/mcp_runtime.gd"

var _server: MCPServerScript = null
var _panel: Control = null
var _dock: Control = null
var _export_filter: EditorExportPlugin = null


func _enter_tree() -> void :


	_install_runtime_autoload()





	_export_filter = ExportFilterScript.new()
	add_export_plugin(_export_filter)

	_server = MCPServerScript.new()
	_server.name = "GodotMCPServer"
	_server.plugin = self
	add_child(_server)
	_server.setup()



	var port: = _port()


	if _autostart():
		var err: = _server.start_server(port)
		if err == OK:
			print("[beckett] server listening on " + MCPClientConfig.mcp_url(_server.http.port, _server.auth_token())
				+ (" (token auth on)" if _server.auth_enabled() else ""))
		else:
			push_error("[beckett] failed to start server: %s" % error_string(err))






	if _auto_write_config():
		MCPClientConfig.ensure_auto(_server.http.port if _server.is_running() else port, _server.auth_token())


	_panel = PanelScript.new()
	_panel.server = _server
	_panel.plugin = self
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL








	_dock = ScrollContainer.new()
	_dock.name = "Beckett"
	_dock.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_dock.add_child(_panel)
	add_control_to_dock(EditorPlugin.DOCK_SLOT_RIGHT_UL, _dock)
	_reveal_dock_once()








func _reveal_dock_once() -> void :
	if bool(ProjectSettings.get_setting("beckett/dock_revealed", false)):
		return
	ProjectSettings.set_setting("beckett/dock_revealed", true)
	ProjectSettings.save()

	get_tree().create_timer(0.7).timeout.connect(_bring_dock_to_front)


func _bring_dock_to_front() -> void :
	if not is_instance_valid(_dock):
		return
	var p: Node = _dock.get_parent()
	while p != null and not (p is TabContainer):
		p = p.get_parent()
	if p is TabContainer:
		var idx: = _dock.get_index()
		if idx >= 0:
			(p as TabContainer).current_tab = idx


func _exit_tree() -> void :
	if is_instance_valid(_dock):
		remove_control_from_docks(_dock)
		_dock.free()
	_dock = null
	_panel = null
	if is_instance_valid(_server):
		_server.stop_server()
		_server.queue_free()
	_server = null
	if _export_filter != null:
		remove_export_plugin(_export_filter)
	_export_filter = null
	if ProjectSettings.has_setting("autoload/" + RUNTIME_AUTOLOAD):
		remove_autoload_singleton(RUNTIME_AUTOLOAD)








func _install_runtime_autoload() -> void :
	var key: = "autoload/" + RUNTIME_AUTOLOAD
	if not ProjectSettings.has_setting(key):
		add_autoload_singleton(RUNTIME_AUTOLOAD, RUNTIME_SCRIPT)
		return
	if _autoload_target(str(ProjectSettings.get_setting(key, ""))) != LEGACY_RUNTIME_SCRIPT:
		return
	remove_autoload_singleton(RUNTIME_AUTOLOAD)
	add_autoload_singleton(RUNTIME_AUTOLOAD, RUNTIME_SCRIPT)




	var err: = ProjectSettings.save()
	if err != OK:
		push_warning("[beckett] could not save project.godot after re-pointing the runtime autoload: %s" % error_string(err))
		return
	print("[beckett] runtime autoload re-pointed at the export-safe stub (%s)" % RUNTIME_SCRIPT)








static func _autoload_target(value: String) -> String:
	var p: = value.trim_prefix("*")
	if not p.begins_with("uid://"):
		return p
	var id: = ResourceUID.text_to_id(p)
	if id == ResourceUID.INVALID_ID or not ResourceUID.has_id(id):
		return p
	return ResourceUID.get_id_path(id)




func _port() -> int:
	return MCPClientConfig.configured_port()


func _autostart() -> bool:
	var env: = OS.get_environment("BECKETT_ENABLE")
	if env != "":
		return env == "1" or env.to_lower() == "true"
	return bool(ProjectSettings.get_setting("beckett/autostart", true))


func _auto_write_config() -> bool:

	var env: = OS.get_environment("BECKETT_AUTO_CONFIG")
	if env != "":
		return env == "1" or env.to_lower() == "true"
	return bool(ProjectSettings.get_setting("beckett/auto_write_client_config", true))
