extends RefCounted




const DISCORD: = "https://discord.gg/3NkqtGPAPP"




static func open(url: String) -> bool:
	if url == "" or OS.has_feature("web"):
		return false
	return OS.shell_open(url) == OK
