extends RefCounted








static var _queue: Array[Callable] = []
static var _hooked: = false


static func push(fn: Callable) -> void :
	_queue.append(fn)
	if _hooked:
		return
	var tree: = Engine.get_main_loop() as SceneTree
	if tree == null:
		fn.call()
		_queue.clear()
		return
	_hooked = true
	tree.process_frame.connect(_drain)




static func flush() -> void :
	while not _queue.is_empty():
		var fn: Callable = _queue.pop_front()
		if fn.is_valid():
			fn.call()


static func _drain() -> void :
	while not _queue.is_empty():
		var fn: Callable = _queue.pop_front()
		if fn.is_valid():
			fn.call()
			return
	_hooked = false
	(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_drain)
