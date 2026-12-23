extends RefCounted

## Karakter seçimi / lobi önizlemesinin main.tscn + antrenman haritasını önceden yükler.
## Madde 1321: ilk sürüm kendi Thread'inde yüklüyordu. Madde 1330: Godot 4.7.2'de bu iş parçacığı, lobi / karakter
## seçimi ana iş parçacığında kaynak yüklerken KİLİTLENİYOR (iki iş parçacığı da Wait'te, CPU 0; oda kurunca %100
## yeniden üretildi). Artık HİÇ iş parçacığı yok: aynı bağımlılık-önce sıralama ana iş parçacığında, kareye yayılmış
## zaman bütçesiyle yüklenir (aynı anda iki yükleyici olmadığı için kilitlenme olamaz). Bu dosyaya hiçbir iş
## parçacığı / iş parçacığı havuzu / eşzamansız yükleme isteği EKLEME (kilit: tests/test_showcase_preload.gd).

const LoadingScreenScript: GDScript = preload("res://scripts/loading_screen.gd")
const FxWarmupScript := preload("res://scripts/fx_warmup.gd")
const MAIN_PATH := "res://scenes/main.tscn"
const MAP_PATH := "res://scenes/antrenman_baked.tscn"
const ROOTS: Array[String] = [MAIN_PATH, MAP_PATH]
const NO_DEP_SCAN_EXT: Array[String] = ["png", "jpg", "webp", "svg", "wav", "mp3", "ogg", "ttf", "otf", "gdshader"]
## Kare başına en çok bu kadar mikrosaniye iş (tek bir load bunu aşabilir; dilim sonrası kontrol edilir).
const BG_BUDGET_US := 4000
const FG_BUDGET_US := 14000

static var _started: bool = false
static var _done: bool = false
static var _fg: bool = false
static var _refs: Array = []
static var _main_ps: PackedScene = null
static var _map_ps: PackedScene = null
static var _poller: Callable = Callable()
# Dilimli yükleme durumu (pause() sonrası kaldığı yerden sürer).
static var _root_idx: int = 0
static var _phase: int = 0 # 0 = tarama, 1 = bağımlılık yükleme, 2 = kök sahne
static var _stack: Array = []
static var _seen: Dictionary = {}
static var _order: Array = []
static var _roots: Array = []
static var _plan: Array = []
static var _plan_i: int = 0


static func enabled() -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return false
	for a: String in OS.get_cmdline_args():
		if a == "-s" or a == "--script":
			return false
	return true


static func start(tree: SceneTree) -> void:
	if _done:
		FxWarmupScript.start(tree) # açılışta yüklendiyse sahneler hazır: yalnız efekt ısınması kalır (kendi bütçesiyle)
		return
	if _started or tree == null or not enabled():
		return
	_started = true
	_poller = _poll.bind(tree)
	tree.process_frame.connect(_poller)


## Önizlemeyi BEKLEYEN ekran (lobi / karakter seçimi) hızlı bütçe ister; ana menü arka planda yavaş yükler.
static func set_foreground(on: bool) -> void:
	_fg = on


## Ana menüden sahne değişmeden önce çağrılır (await'li çağrılar uyumlu kalsın diye aynı imza). İş parçacığı olmadığı
## için beklenecek bir şey yok: dilimleme durur, durum korunur, sonraki start() kaldığı yerden sürer.
static func pause(tree: SceneTree) -> void:
	_stop_polling(tree)


## Açılış ekranı (boot_screen.gd, madde 1412) main.tscn + haritayı açılışın arkasında yükledi: tutulacak kaynakları ve
## iki sahneyi devralır; ikisi de geldiyse menüde / lobide yüklenecek HİÇBİR ŞEY kalmaz.
static func adopt_boot(refs: Array) -> void:
	for r: Variant in refs:
		var res := r as Resource
		if res == null:
			continue
		_refs.append(res)
		if res.resource_path == MAIN_PATH and res is PackedScene:
			_main_ps = res as PackedScene
		elif res.resource_path == MAP_PATH and res is PackedScene:
			_map_ps = res as PackedScene
	if _main_ps != null and _map_ps != null:
		_done = true


static func is_running() -> bool:
	return _started and not _done


static func is_done() -> bool:
	return _done


static func main_scene() -> PackedScene:
	return _main_ps


static func map_scene() -> PackedScene:
	return _map_ps


static func _stop_polling(tree: SceneTree) -> void:
	if tree != null and _poller.is_valid() and tree.process_frame.is_connected(_poller):
		tree.process_frame.disconnect(_poller)
	_started = false


static func _poll(tree: SceneTree) -> void:
	run_slice(FG_BUDGET_US if _fg else BG_BUDGET_US)
	if _done:
		_stop_polling(tree)
		_started = false
		FxWarmupScript.start(tree)


## Bütçe dolana ya da iş bitene kadar yükler. Testler doğrudan çağırır.
static func run_slice(budget_us: int) -> void:
	var t0: int = Time.get_ticks_usec()
	while not _done and Time.get_ticks_usec() - t0 < budget_us:
		_step_once()


static func _step_once() -> void:
	if _root_idx >= ROOTS.size():
		_done = true
		return
	var root_path: String = ROOTS[_root_idx]
	if _phase == 0:
		if _stack.is_empty() and _seen.is_empty():
			_stack = [root_path]
		if _stack.is_empty():
			_plan = LoadingScreenScript.load_plan(_order, _roots, root_path)
			_plan_i = 0
			_phase = 1
			return
		var path: String = _stack.pop_back()
		if _seen.has(path):
			return
		_seen[path] = true
		if not NO_DEP_SCAN_EXT.has(path.get_extension().to_lower()):
			for d: String in ResourceLoader.get_dependencies(path):
				var dp: String = LoadingScreenScript._dep_path(d)
				if path == root_path and dp.get_extension() == "gd":
					_roots.append(dp)
				if dp != "" and not _seen.has(dp):
					_stack.append(dp)
		_order.append(path)
	elif _phase == 1:
		if _plan_i >= _plan.size():
			_phase = 2
			return
		var p: String = _plan[_plan_i]
		_plan_i += 1
		if not ResourceLoader.has_cached(p) and ResourceLoader.exists(p):
			var r: Resource = ResourceLoader.load(p)
			if r:
				_refs.append(r)
	else:
		var res: Resource = ResourceLoader.load(root_path)
		if res:
			_refs.append(res)
			if root_path == MAIN_PATH:
				_main_ps = res as PackedScene
			else:
				_map_ps = res as PackedScene
		_root_idx += 1
		_phase = 0
		_stack = []
		_seen = {}
		_order = []
		_roots = []
		_plan = []
		_plan_i = 0
