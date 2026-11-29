extends RefCounted



static var _sheets: = {}
static var _pending: = {}
static var _generation: = 0


static func _key(texture: Texture2D, columns: int, rows: int) -> String:
	return "%d:%d:%d" % [texture.get_instance_id(), columns, rows]



static func frame(texture: Texture2D, columns: int, rows: int, index: int) -> PackedVector2Array:
	if texture == null or columns < 1 or rows < 1 or columns > texture.get_width() or rows > texture.get_height() or index < 0 or index >= columns * rows:
		return PackedVector2Array()
	var key: = _key(texture, columns, rows)
	if not _sheets.has(key):
		prepare_sheet(texture, columns, rows)
	if not _sheets.has(key):
		return PackedVector2Array()
	return _sheets[key].frames[index]


static func prepare_sheet(texture: Texture2D, columns: int, rows: int) -> void :
	if texture == null or columns < 1 or rows < 1 or columns > texture.get_width() or rows > texture.get_height():
		return
	var key: = _key(texture, columns, rows)
	var tree: = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	while _pending.has(key):
		await tree.process_frame
	if _sheets.has(key):
		return
	_pending[key] = true
	var generation: = _generation
	var image: = texture.get_image()
	if image == null:
		_pending.erase(key)
		return
	var result: = {"frames": []}
	if OS.has_feature("threads"):
		var task: = WorkerThreadPool.add_task(_build_sheet.bind(image, columns, rows, result))
		while not WorkerThreadPool.is_task_completed(task):
			await tree.process_frame
		WorkerThreadPool.wait_for_task_completion(task)
	else:

		image = image.duplicate() as Image
		image.convert(Image.FORMAT_RGBA8)
		var pixels: = image.get_data()
		var size: = Vector2i(image.get_width() / columns, image.get_height() / rows)
		var budget: = Time.get_ticks_usec()
		for i in columns * rows:
			result.frames.append(_frame_outline(pixels, image.get_width(), size, i % columns, i / columns))
			if Time.get_ticks_usec() - budget > 4000:
				await tree.process_frame
				budget = Time.get_ticks_usec()
	if generation == _generation:

		_sheets[key] = {"texture": texture, "frames": result.frames}
	_pending.erase(key)


static func _build_sheet(source: Image, columns: int, rows: int, result: Dictionary) -> void :
	var image: = source.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	var pixels: = image.get_data()
	var size: = Vector2i(image.get_width() / columns, image.get_height() / rows)
	var frames: Array[PackedVector2Array] = []
	for i in columns * rows:
		frames.append(_frame_outline(pixels, image.get_width(), size, i % columns, i / columns))
	result.frames = frames


static func _frame_outline(pixels: PackedByteArray, width: int, size: Vector2i, col: int, row: int) -> PackedVector2Array:
	var points: = PackedVector2Array()
	for y in size.y:
		for x in size.x:
			var p: = ((row * size.y + y) * width + col * size.x + x) * 4 + 3
			if pixels[p] < 51:
				continue
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1\
			or pixels[p - 4] < 51 or pixels[p + 4] < 51\
			or pixels[p - width * 4] < 51 or pixels[p + width * 4] < 51:
				points.append(Vector2(x, y))
	return points


static func clear() -> void :
	_generation += 1
	_sheets.clear()
