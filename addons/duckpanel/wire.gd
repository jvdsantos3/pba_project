extends RefCounted






const MAX_NAME_CHARS: = 255
const MAX_PROPS: = 255
const MAX_VALUE_BYTES: = 8 * 1024
const MAX_DEPTH: = 3
const MAX_BACKOFF_MS: = 300000


static func uuid4() -> String:
	var bytes: = Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 15) | 64
	bytes[8] = (bytes[8] & 63) | 128
	var hex: = bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [
		hex.substr(0, 8), 
		hex.substr(8, 4), 
		hex.substr(12, 4), 
		hex.substr(16, 4), 
		hex.substr(20, 12), 
	]



static func encode(json_text: String) -> PackedByteArray:
	return json_text.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)



static func classify(http_result: int, status: int) -> String:
	if http_result != HTTPRequest.RESULT_SUCCESS:
		return "retry"
	if status >= 200 and status < 300:
		return "ok"


	if status == 429 or status >= 500:
		return "retry"
	return "drop"




static func invalid_reason(event: String, props: Dictionary) -> String:
	if event.is_empty() or event.length() > MAX_NAME_CHARS:
		return "the event name must be 1 to %d characters" % MAX_NAME_CHARS
	if props.size() > MAX_PROPS:
		return "the event has %d properties, the limit is %d" % [props.size(), MAX_PROPS]
	for name in props:



		var nested: = 1 + _depth(props[name])
		if nested > MAX_DEPTH:
			return "the property '%s' nests %d levels deep" % [name, nested]


		var infinite: = _infinite_path(props[name], str(name))
		if not infinite.is_empty():
			return "the property '%s' is infinite" % infinite
		var bytes: = JSON.stringify(props[name]).to_utf8_buffer().size()
		if bytes > MAX_VALUE_BYTES:
			return "the property '%s' is %d bytes serialized" % [name, bytes]
	return ""



static func backoff_ms(attempts: int, rand01: float) -> int:
	var base: = mini(MAX_BACKOFF_MS, 1000 * (1 << mini(attempts, 20)))
	return int(round(base * (0.8 + rand01 * 0.4)))




static func _infinite_path(value: Variant, path: String, budget: int = MAX_DEPTH + 1) -> String:
	if budget <= 0:
		return ""
	if value is float and is_inf(value):
		return path
	if value is Dictionary:
		for key in value:
			var found: = _infinite_path(value[key], "%s.%s" % [path, key], budget - 1)
			if not found.is_empty():
				return found

	if value is Array or value is PackedFloat32Array or value is PackedFloat64Array:
		for i in value.size():
			var found: = _infinite_path(value[i], "%s[%d]" % [path, i], budget - 1)
			if not found.is_empty():
				return found
	return ""




static func _depth(value: Variant, budget: int = MAX_DEPTH + 1) -> int:
	if budget <= 0:
		return MAX_DEPTH + 1
	var deepest: = 0
	if value is Dictionary:
		for key in value:
			deepest = maxi(deepest, _depth(value[key], budget - 1))
		return 1 + deepest
	if value is Array:
		for item in value:
			deepest = maxi(deepest, _depth(item, budget - 1))
		return 1 + deepest
	return 0
