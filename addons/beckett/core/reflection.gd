@tool
extends RefCounted
class_name BeckettReflect











static func resolve(target: String) -> Object:
	if target == null or target.is_empty():
		return null
	if target.begins_with("res://") or target.begins_with("uid://"):
		return ResourceLoader.load(target)
	var root: = EditorInterface.get_edited_scene_root()
	if root != null:
		if target == "." or target == "/root" or target == root.name:
			return root
		var n: = root.get_node_or_null(NodePath(target))
		if n != null:
			return n
		n = root.find_child(target, true, false)
		if n != null:
			return n





		var walked: = _resolve_property_walk(root, target)
		if walked != null:
			return walked
	return null





static func _resolve_property_walk(root: Node, target: String) -> Object:
	var parts: = target.split("/", false)
	if parts.size() < 2:
		return null
	var node: Node = null
	var consumed: = 0
	for split_at in range(parts.size() - 1, 0, -1):
		var node_path: = "/".join(parts.slice(0, split_at))
		var cand: = root.get_node_or_null(NodePath(node_path))
		if cand != null:
			node = cand
			consumed = split_at
			break
	if node == null:
		return null
	var cur: Object = node
	for i in range(consumed, parts.size()):
		var v: Variant = cur.get(parts[i])
		if v is Object:
			cur = v
		else:
			return null
	return cur



const NEAREST_MAX_QUERY: = 64


const NEAREST_MAX_CANDIDATES: = 4000









static func nearest(query: String, candidates: Array, limit: int = 3) -> Array:
	var q: = query.strip_edges().to_lower()
	if q.is_empty() or q.length() > NEAREST_MAX_QUERY or candidates.is_empty() or limit <= 0:
		return []
	var budget: int = maxi(1, q.length() / 4)


	var buckets: Array = []
	for _i in range(budget + 1):
		buckets.append([])
	var seen: Dictionary = {}
	var n: int = mini(candidates.size(), NEAREST_MAX_CANDIDATES)
	for i in range(n):
		var c: = str(candidates[i])
		if c.is_empty() or seen.has(c):
			continue
		seen[c] = true
		var lc: = c.to_lower()


		if absi(lc.length() - q.length()) > budget:
			continue
		var d: = _lev(q, lc)
		if d <= budget:
			buckets[d].append(c)
	var out: Array = []
	for d in range(buckets.size()):
		for c in buckets[d]:
			out.append(c)
			if out.size() >= limit:
				return out
	return out




static func _lev(a: String, b: String) -> int:
	var la: = a.length()
	var lb: = b.length()
	if la == 0:
		return lb
	if lb == 0:
		return la
	var prev: = PackedInt32Array()
	prev.resize(lb + 1)
	var cur: = PackedInt32Array()
	cur.resize(lb + 1)
	for j in range(lb + 1):
		prev[j] = j
	for i in range(1, la + 1):
		cur[0] = i
		var ca: = a.unicode_at(i - 1)
		for j in range(1, lb + 1):
			var cost: = 0 if ca == b.unicode_at(j - 1) else 1
			cur[j] = mini(mini(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost)
		var swap: = prev
		prev = cur
		cur = swap
	return prev[lb]



static func method_signature(m: Dictionary) -> String:
	var arg_strs: Array = []
	for a in m.get("args", []):
		arg_strs.append("%s %s" % [_type_name(a), str(a.get("name", "arg"))])
	var ret: = "void"
	if m.has("return"):
		ret = _type_name(m["return"])
	return "%s %s(%s)" % [ret, str(m.get("name", "?")), ", ".join(arg_strs)]



static func properties_of(obj: Object) -> Dictionary:
	var out: Dictionary = {}
	for p in obj.get_property_list():
		var usage: int = int(p.get("usage", 0))
		if (usage & PROPERTY_USAGE_EDITOR) == 0:
			continue
		if (usage & PROPERTY_USAGE_GROUP) != 0 or (usage & PROPERTY_USAGE_CATEGORY) != 0:
			continue
		var name: String = p.get("name", "")
		if name.is_empty():
			continue
		out[name] = to_json_safe(obj.get(name))
	return out



static func _type_name(entry: Dictionary) -> String:
	var t: int = int(entry.get("type", TYPE_NIL))
	if t == TYPE_OBJECT:
		var cn: = str(entry.get("class_name", ""))
		return cn if not cn.is_empty() else "Object"
	return type_string(t)



static func to_json_safe(v: Variant) -> Variant:
	var t: = typeof(v)
	match t:
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME:
			return v if t != TYPE_STRING_NAME else String(v)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return {"x": v.x, "y": v.y}
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return {"x": v.x, "y": v.y, "z": v.z}
		TYPE_VECTOR4, TYPE_VECTOR4I:
			return {"x": v.x, "y": v.y, "z": v.z, "w": v.w}
		TYPE_COLOR:
			return {"r": v.r, "g": v.g, "b": v.b, "a": v.a}
		TYPE_OBJECT:
			if v == null:
				return null
			if v is Resource and not (v as Resource).resource_path.is_empty():
				return {"_object": (v as Resource).resource_path, "class": v.get_class()}
			if v is Node:
				return {"_node": str((v as Node).name), "class": v.get_class()}
			return {"_object": v.get_class()}
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			var arr: Array = []
			for e in v:
				arr.append(to_json_safe(e))
			return arr
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k in v:
				d[str(k)] = to_json_safe(v[k])
			return d
		_:

			return var_to_str(v)




static func coerce_for_property(obj: Object, prop: String, value: Variant) -> Variant:
	var cur: Variant = obj.get(prop)
	var want: = typeof(cur)




	if want == TYPE_NIL:
		want = _declared_type(obj, prop)
	return coerce_to_type(value, want)




static func _declared_type(obj: Object, prop: String) -> int:
	for p in obj.get_property_list():
		if str(p.get("name", "")) == prop:
			return int(p.get("type", TYPE_NIL))
	return TYPE_NIL


static func coerce_to_type(value: Variant, want: int) -> Variant:



	if value is String:
		var raw: = (value as String).strip_edges()
		if raw.begins_with("[") or raw.begins_with("{"):
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Array or parsed is Dictionary:
				value = parsed
	var have: = typeof(value)
	if have == want:
		return value

	match want:
		TYPE_VECTOR2:
			return _to_vec(value, 2, false)
		TYPE_VECTOR2I:
			return _to_vec(value, 2, true)
		TYPE_VECTOR3:
			return _to_vec(value, 3, false)
		TYPE_VECTOR3I:
			return _to_vec(value, 3, true)
		TYPE_VECTOR4:
			return _to_vec(value, 4, false)
		TYPE_VECTOR4I:
			return _to_vec(value, 4, true)
		TYPE_COLOR:
			if value is String:
				return Color(value)
			if value is Array and value.size() >= 3:
				return Color(value[0], value[1], value[2], value[3] if value.size() > 3 else 1.0)
			if value is Dictionary:
				return Color(value.get("r", 0), value.get("g", 0), value.get("b", 0), value.get("a", 1.0))
			return Color()
		TYPE_INT:
			return int(value) if (value is float or value is String) else value
		TYPE_FLOAT:
			return float(value) if (value is int or value is String) else value
		TYPE_BOOL:
			if value is String:
				return value.to_lower() in ["1", "true", "yes"]
			return bool(value)
		TYPE_STRING, TYPE_STRING_NAME:
			return str(value)
		_:

			if value is String:
				var parsed: Variant = str_to_var(value)
				if parsed != null:
					return parsed
			return value


static func _to_vec(value: Variant, dim: int, as_int: bool) -> Variant:
	var comps: Array = []
	if value is String:



		var parsed: Variant = str_to_var(value)
		match typeof(parsed):
			TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_VECTOR3, TYPE_VECTOR3I, TYPE_VECTOR4, TYPE_VECTOR4I:
				return parsed
		for part in value.split(" ", false):
			comps.append(float(part))
	elif value is Array:
		for e in value:
			comps.append(float(e))
	elif value is Dictionary:
		comps = [value.get("x", 0), value.get("y", 0), value.get("z", 0), value.get("w", 0)]
	while comps.size() < dim:
		comps.append(0.0)
	if dim == 2:
		return Vector2i(comps[0], comps[1]) if as_int else Vector2(comps[0], comps[1])
	if dim == 3:
		return Vector3i(comps[0], comps[1], comps[2]) if as_int else Vector3(comps[0], comps[1], comps[2])
	return Vector4i(comps[0], comps[1], comps[2], comps[3]) if as_int else Vector4(comps[0], comps[1], comps[2], comps[3])
