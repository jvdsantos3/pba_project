extends RefCounted



static func resource(path: String) -> Resource:
	if not ResourceLoader.exists(path):
		return null
	if ResourceLoader.has_cached(path):
		return ResourceLoader.get_cached_ref(path)
	var tree: = Engine.get_main_loop() as SceneTree
	if tree == null or not OS.has_feature("threads"):
		return load(path)
	var status: = ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		if ResourceLoader.load_threaded_request(path) != OK:
			return null
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		return ResourceLoader.load_threaded_get(path)
	if ResourceLoader.has_cached(path):
		return ResourceLoader.get_cached_ref(path)
	return null


static func cpu(work: Callable) -> Variant:
	var tree: = Engine.get_main_loop() as SceneTree
	if tree == null or not OS.has_feature("threads"):
		return work.call()
	var result: = {"value": null}
	var task: = WorkerThreadPool.add_task(_run.bind(work, result))
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return result.value


static func _run(work: Callable, result: Dictionary) -> void :
	result.value = work.call()





static var _orphan_paths: Array[String] = []
static var _orphan_tasks: Array[int] = []


static func abandon(paths: Array, tasks: Array = []) -> void :
	for p in paths:
		_orphan_paths.append(String(p))
	for t in tasks:
		_orphan_tasks.append(int(t))



static func release_abandoned() -> void :
	var tree: = Engine.get_main_loop() as SceneTree
	while not _orphan_paths.is_empty() or not _orphan_tasks.is_empty():
		for i in range(_orphan_tasks.size() - 1, -1, -1):
			if WorkerThreadPool.is_task_completed(_orphan_tasks[i]):
				WorkerThreadPool.wait_for_task_completion(_orphan_tasks[i])
				_orphan_tasks.remove_at(i)
		for i in range(_orphan_paths.size() - 1, -1, -1):
			var st: = ResourceLoader.load_threaded_get_status(_orphan_paths[i])
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				ResourceLoader.load_threaded_get(_orphan_paths[i])
			_orphan_paths.remove_at(i)
		if (_orphan_paths.is_empty() and _orphan_tasks.is_empty()) or tree == null:
			return
		await tree.process_frame
