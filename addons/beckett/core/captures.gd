@tool
extends RefCounted
class_name BeckettCaptures


















const DIR: = "user://beckett_captures"
const MAX_KEEP: = 20
const ID_PATTERN: = "^[0-9a-f]{16}\\.(png|jpg|webp)$"

const _MIME_BY_EXT: = {
	"png": "image/png", 
	"jpg": "image/jpeg", 
	"webp": "image/webp", 
}



static func is_valid_id(id: String) -> bool:
	var re: = RegEx.new()
	re.compile(ID_PATTERN)
	return re.search(id) != null




static func ext_for_mime(mime: String) -> String:
	var m: = mime.to_lower()
	if m.contains("jpeg") or m.contains("jpg"):
		return "jpg"
	if m.contains("webp"):
		return "webp"
	return "png"


static func mime_for_id(id: String) -> String:
	return str(_MIME_BY_EXT.get(id.get_extension().to_lower(), "image/png"))





static func store(data_base64: String, mime: String) -> Dictionary:
	var bytes: = Marshalls.base64_to_raw(data_base64)
	if bytes.is_empty():
		return {"error": "capture data was empty or not valid base64"}
	if not DirAccess.dir_exists_absolute(DIR):
		var derr: = DirAccess.make_dir_recursive_absolute(DIR)
		if derr != OK:
			return {"error": "could not create %s (%s)" % [DIR, error_string(derr)]}
	var id: = _mint_id(ext_for_mime(mime))


	if not is_valid_id(id):
		return {"error": "internal: generated capture id failed validation"}
	var path: = DIR + "/" + id
	var f: = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"error": "could not write %s (%s)" % [path, error_string(FileAccess.get_open_error())]}
	f.store_buffer(bytes)
	f.close()
	_prune()
	return {
		"id": id, 
		"uri": "capture://" + id, 
		"path": ProjectSettings.globalize_path(path), 
		"bytes": bytes.size(), 
		"mime": mime_for_id(id), 
	}



static func list_entries() -> Array:
	var out: Array = []
	var dir: = DirAccess.open(DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		if not is_valid_id(f):
			continue
		var path: = DIR + "/" + f
		out.append({
			"id": f, 
			"uri": "capture://" + f, 
			"bytes": _size_of(path), 
			"modified": FileAccess.get_modified_time(path), 
		})






	out.sort_custom( func(a, b): return str(a["id"]) > str(b["id"]))
	return out




static func read_id(id: String) -> Dictionary:
	if not is_valid_id(id):
		return {"ok": false, "error": "not a capture id: %s" % id}
	var path: = DIR + "/" + id
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "capture %s is gone (the store keeps only the newest %d)" % [id, MAX_KEEP]}
	var bytes: = FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return {"ok": false, "error": "capture %s could not be read" % id}
	return {"ok": true, "mime": mime_for_id(id), "blob": Marshalls.raw_to_base64(bytes)}



static func path_for(id: String) -> String:
	if not is_valid_id(id):
		return ""
	return ProjectSettings.globalize_path(DIR + "/" + id)























static var _seq: int = 0

static func _mint_id(ext: String) -> String:
	var ms: = int(Time.get_unix_time_from_system() * 1000.0)
	_seq = (_seq + 1) & 4095
	return "%011x%03x%02x.%s" % [ms & 17592186044415, _seq, randi() & 255, ext]


static func _prune() -> void :
	var entries: = list_entries()
	if entries.size() <= MAX_KEEP:
		return
	for i in range(MAX_KEEP, entries.size()):
		DirAccess.remove_absolute(DIR + "/" + str(entries[i]["id"]))


static func _size_of(path: String) -> int:
	var f: = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var n: = f.get_length()
	f.close()
	return int(n)
