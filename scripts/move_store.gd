extends RefCounted






const Dex: = preload("res://scripts/dex.gd")
const MOVES_PATH: = "res://data/moves.json"





static func patch_move(text: String, id: String, changes: Dictionary) -> String:
	if changes.is_empty():
		return text
	var lines: = text.split("\n")
	var needle: = "{\"id\": %s," % JSON.stringify(id)
	for i in lines.size():
		if lines[i].contains(needle):
			var line: String = lines[i]
			for key in changes:
				line = _patch_line(line, String(key), changes[key])
			lines[i] = line
			return "\n".join(lines)
	return text



static func save(id: String, changes: Dictionary, path: = MOVES_PATH) -> bool:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text: = f.get_as_text()
	f.close()
	var out: = patch_move(text, id, changes)
	var w: = FileAccess.open(path, FileAccess.WRITE)
	if w == null:
		return false
	w.store_string(out)
	w.close()
	Dex.reload()
	return true




static func species_windup_after(mv: Dictionary, species: String, windup: float) -> Variant:
	var d: Dictionary = (mv.get("species_windup", {}) as Dictionary).duplicate()
	if windup < 0.0:
		d.erase(species)
	else:
		d[species] = windup
	return d if not d.is_empty() else null



static func _entries(line: String) -> Array:
	var out: Array = []
	var depth: = 0
	var i: = 0
	var n: = line.length()
	while i < n:
		var c: = line[i]
		if c == "\"":
			var j: = _string_end(line, i)
			if depth == 1:
				var key: = line.substr(i + 1, j - i - 1)
				var k: = j + 1
				while k < n and line[k] in ": ":
					k += 1
				var ve: = _value_end(line, k)
				out.append({"key": key, "ks": i, "vs": k, "ve": ve})
				i = ve
				continue
			i = j + 1
			continue
		if c == "{":
			depth += 1
		elif c == "}":
			depth -= 1
		i += 1
	return out



static func _string_end(s: String, i: int) -> int:
	var j: = i + 1
	while j < s.length():
		if s[j] == "\\":
			j += 2
			continue
		if s[j] == "\"":
			return j
		j += 1
	return s.length() - 1



static func _value_end(s: String, k: int) -> int:
	var depth: = 0
	var j: = k
	while j < s.length():
		var c: = s[j]
		if c == "\"":
			j = _string_end(s, j) + 1
			continue
		if c == "{" or c == "[":
			depth += 1
		elif c == "}" or c == "]":
			if depth == 0:
				return j
			depth -= 1
		elif c == "," and depth == 0:
			return j
		j += 1
	return j


static func _patch_line(line: String, key: String, value: Variant) -> String:
	var entries: = _entries(line)

	var dot: = key.find(".")
	if dot > 0:
		var top: = key.substr(0, dot)
		var rest: = key.substr(dot + 1)
		for en in entries:
			if en.key == top and line.substr(en.vs, 1) == "{":
				var inner: = line.substr(en.vs, en.ve - en.vs)
				return line.substr(0, en.vs) + _patch_line(inner, rest, value) + line.substr(en.ve)
		if value == null or entries.is_empty():
			return line
		return _patch_line(line, top, {rest: value})
	var hit: = -1
	for e in entries.size():
		if entries[e].key == key:
			hit = e
			break
	if hit >= 0:
		var en: Dictionary = entries[hit]
		if value == null:
			if hit + 1 < entries.size():
				return line.substr(0, en.ks) + line.substr(entries[hit + 1].ks)
			var cut: int = entries[hit - 1].ve if hit > 0 else en.ks
			return line.substr(0, cut) + line.substr(en.ve)
		var old: = line.substr(en.vs, en.ve - en.vs)
		return line.substr(0, en.vs) + _format(value, old) + line.substr(en.ve)
	if value == null or entries.is_empty():
		return line
	var at: int = entries[entries.size() - 1].ve
	return line.substr(0, at) + ", \"%s\": %s" % [key, _format(value, "")] + line.substr(at)



static func _format(v: Variant, old: String) -> String:
	match typeof(v):
		TYPE_INT:
			return str(v) if not old.contains(".") else "%.1f" % float(v)
		TYPE_FLOAT:
			var f: float = v
			var as_int: = old != "" and not old.contains(".") and not old.contains("e") and is_equal_approx(f, round(f))
			if as_int:
				return str(int(round(f)))
			var s: = String.num(f)
			if not s.contains(".") and not s.contains("e"):
				s += ".0"
			return s
		TYPE_STRING:
			return JSON.stringify(v)
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_DICTIONARY:
			var parts: PackedStringArray = []
			for k in v:
				parts.append("%s: %s" % [JSON.stringify(String(k)), _format(v[k], "")])
			return "{" + ", ".join(parts) + "}"
		TYPE_ARRAY:
			var items: PackedStringArray = []
			for x in v:
				items.append(_format(x, ""))
			return "[" + ", ".join(items) + "]"
	return JSON.stringify(v)
