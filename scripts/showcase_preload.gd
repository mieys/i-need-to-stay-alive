extends RefCounted


const LoadingScreenScript: GDScript = preload("res://scripts/loading_screen.gd")
const FxWarmupScript := preload("res://scripts/fx_warmup.gd")
const MAIN_PATH := "res://scenes/main.tscn"
const MAP_PATH := "res://scenes/antrenman_baked.tscn"
const NO_DEP_SCAN_EXT: Array[String] = ["png", "jpg", "webp", "svg", "wav", "mp3", "ogg", "ttf", "otf", "gdshader"]

static var _thread: Thread = null
static var _mutex := Mutex.new()
static var _abort: bool = false
static var _started: bool = false
static var _done: bool = false
static var _refs: Array = []
static var _main_ps: PackedScene = null
static var _map_ps: PackedScene = null
static var _poller: Callable = Callable()


static func enabled() -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return false
	for a: String in OS.get_cmdline_args():
		if a == "-s" or a == "--script":
			return false
	return true


static func start(tree: SceneTree) -> void:
	if _started or tree == null or not enabled():
		return
	_started = true
	_thread = Thread.new()
	_thread.start(_worker, Thread.PRIORITY_LOW)
	_poller = _poll.bind(tree)
	tree.process_frame.connect(_poller)
	if not tree.root.tree_exiting.is_connected(_shutdown):
		tree.root.tree_exiting.connect(_shutdown, CONNECT_ONE_SHOT)


static func pause(tree: SceneTree) -> void:
	if _thread == null or not _started:
		return
	_mutex.lock()
	_abort = true
	_mutex.unlock()
	while _thread != null and _thread.is_alive():
		await tree.process_frame
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	if tree != null and tree.process_frame.is_connected(_poller):
		tree.process_frame.disconnect(_poller)
	_mutex.lock()
	_abort = false
	_mutex.unlock()
	_started = false


static func is_running() -> bool:
	return _thread != null and _started and not _done


static func is_done() -> bool:
	return _done


static func main_scene() -> PackedScene:
	return _main_ps


static func map_scene() -> PackedScene:
	return _map_ps


static func _poll(tree: SceneTree) -> void:
	if _thread == null or _thread.is_alive():
		return
	_thread.wait_to_finish()
	_thread = null
	_done = true
	tree.process_frame.disconnect(_poller)
	FxWarmupScript.start(tree)


static func _shutdown() -> void:
	_mutex.lock()
	_abort = true
	_mutex.unlock()
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null


static func _aborted() -> bool:
	_mutex.lock()
	var a: bool = _abort
	_mutex.unlock()
	return a


static func _worker() -> void:
	for root_path: String in [MAIN_PATH, MAP_PATH]:
		var stack: Array = [root_path]
		var seen: Dictionary = {}
		var order: Array = []
		var roots: Array = []
		while not stack.is_empty():
			if _aborted():
				return
			var path: String = stack.pop_back()
			if seen.has(path):
				continue
			seen[path] = true
			if not NO_DEP_SCAN_EXT.has(path.get_extension().to_lower()):
				for d: String in ResourceLoader.get_dependencies(path):
					var dp: String = LoadingScreenScript._dep_path(d)
					if path == root_path and dp.get_extension() == "gd":
						roots.append(dp)
					if dp != "" and not seen.has(dp):
						stack.append(dp)
			order.append(path)
		for p: String in LoadingScreenScript.load_plan(order, roots, root_path):
			if _aborted():
				return
			if not ResourceLoader.has_cached(p) and ResourceLoader.exists(p):
				var r: Resource = ResourceLoader.load(p)
				if r:
					_refs.append(r)
		if _aborted():
			return
		var res: Resource = ResourceLoader.load(root_path)
		if res:
			_refs.append(res)
			if root_path == MAIN_PATH:
				_main_ps = res as PackedScene
			else:
				_map_ps = res as PackedScene
