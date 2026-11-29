extends RefCounted








static var _by_code: = {}


static func of(code: String) -> Shader:
	var sh: Shader = _by_code.get(code)
	if sh == null:
		sh = Shader.new()
		sh.code = code
		_by_code[code] = sh
	return sh
