extends RefCounted








static func open(url: String) -> bool:
	if url == "" or OS.has_feature("web"):
		return false
	return OS.shell_open(url) == OK
