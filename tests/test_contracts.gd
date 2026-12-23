extends Node

## Kontrat sistemi (scripts/contracts.gd): harita bağlı öldür / hayatta kal / boss / zafer görevleri.
## Hepsi GEÇİCİ dosyada (path_override) - gerçek user://contracts.cfg'ye DOKUNMAZ.

const ContractsScript: GDScript = preload("res://scripts/contracts.gd")

var _tmp: String = ""


func _begin() -> void:
	_tmp = "user://test_contracts_%d.cfg" % Time.get_ticks_usec()
	ContractsScript.set_path_override(_tmp)


func _end() -> void:
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	ContractsScript.set_path_override("")
	_tmp = ""


func _s(map_id: String, kills: int, time: float, boss: int = 0) -> Dictionary:
	return {"map": map_id, "kills": kills, "time": time, "boss_kills": boss}


func test_defs_are_well_formed() -> void:
	var seen: Dictionary = {}
	for d: Dictionary in ContractsScript.DEFS:
		var id: String = str(d["id"])
		assert(not seen.has(id), "kontrat kimliği benzersiz: " + id)
		seen[id] = true
		assert(int(d["target"]) > 0 and int(d["shards"]) > 0, "hedef ve ödül pozitif: " + id)
		assert(["kills", "time", "boss", "victory"].has(str(d["kind"])), "bilinen tür: " + id)
		assert(ContractsScript.title_of(d) != "" and ContractsScript.desc_of(d) != "", "metin üretilir: " + id)


func test_total_kills_accumulate_across_runs_on_that_map_only() -> void:
	_begin()
	var r1: Dictionary = ContractsScript.note_run(_s("dort_kose", 200, 100.0), {})
	assert((r1["done"] as Array).is_empty(), "200/300 henüz bitmez")
	assert(ContractsScript.progress_of(ContractsScript.load_all(), "dk_kills") == 200)
	ContractsScript.note_run(_s("col_ada", 250, 100.0), {})
	assert(ContractsScript.progress_of(ContractsScript.load_all(), "dk_kills") == 200, "başka haritadaki öldürme sayılmaz")
	var r2: Dictionary = ContractsScript.note_run(_s("dort_kose", 150, 100.0), {})
	assert((r2["done"] as Array).has("dk_kills"), "iki koşu toplamı 350 >= 300: %s" % str(r2["done"]))
	assert(int(r2["shards"]) >= 30)
	_end()


func test_same_run_is_not_double_counted() -> void:
	_begin()
	var r1: Dictionary = ContractsScript.note_run(_s("dort_kose", 100, 60.0, 1), {})
	var r2: Dictionary = ContractsScript.note_run(_s("dort_kose", 160, 90.0, 2), r1["applied"])
	var d: Dictionary = ContractsScript.load_all()
	assert(ContractsScript.progress_of(d, "dk_kills") == 160, "zafer + son kayıt aynı koşuyu iki kez saymaz: %d" % ContractsScript.progress_of(d, "dk_kills"))
	assert(ContractsScript.progress_of(d, "dk_boss") == 2, "boss deltası")
	assert(int((r2["applied"] as Dictionary)["kills"]) == 160)
	_end()


func test_run_contracts_take_best_single_run() -> void:
	_begin()
	ContractsScript.note_run(_s("dort_kose", 10, 300.0), {})
	ContractsScript.note_run(_s("dort_kose", 10, 200.0), {})
	assert(ContractsScript.progress_of(ContractsScript.load_all(), "dk_time") == 300, "tek koşu: en iyisi kalır")
	var r: Dictionary = ContractsScript.note_run(_s("dort_kose", 10, 500.0), {})
	assert((r["done"] as Array).has("dk_time"), "8 dakika (480 sn) dolunca biter")
	_end()


func test_any_map_contract_counts_everywhere() -> void:
	_begin()
	var r: Dictionary = ContractsScript.note_run(_s("kis_ada", 320, 100.0), {})
	assert((r["done"] as Array).has("any_run_kills"), "herhangi haritada tek koşuda 300 öldürme")
	_end()


func test_victory_counts_once_and_done_contracts_do_not_repay() -> void:
	_begin()
	var r1: Dictionary = ContractsScript.note_run(_s("dort_kose", 10, 60.0), {}, true)
	assert((r1["done"] as Array).has("dk_win"), "zafer kontratı tamamlandı")
	var r2: Dictionary = ContractsScript.note_run(_s("dort_kose", 10, 60.0), r1["applied"], true)
	assert((r2["done"] as Array).is_empty() and int(r2["shards"]) == 0, "tamamlanan kontrat bir daha ödül vermez")
	var r3: Dictionary = ContractsScript.note_run(_s("col_ada", 10, 60.0), {"victory": true}, true)
	assert(not (r3["done"] as Array).has("col_win"), "aynı koşuda ikinci zafer sayılmaz")
	_end()


func test_progress_survives_a_fresh_load() -> void:
	_begin()
	ContractsScript.note_run(_s("dort_kose", 120, 60.0, 1), {})
	var d: Dictionary = ContractsScript.load_all()
	assert(ContractsScript.progress_of(d, "dk_kills") == 120 and ContractsScript.progress_of(d, "dk_boss") == 1, "kalıcı")
	_end()


func test_touched_scripts_still_compile() -> void:
	for p: String in ["res://scripts/main.gd", "res://scripts/player.gd", "res://scripts/game_manager.gd", "res://scripts/game_over_board.gd"]:
		var sc: GDScript = load(p) as GDScript
		assert(sc != null and sc.can_instantiate(), "derlenmeli: " + p)
	assert("run_boss_kills" in GameManager and "run_contract_applied" in GameManager)


func test_visibility_follows_open_maps() -> void:
	var shown: Array = []
	for d: Dictionary in ContractsScript.DEFS:
		if ContractsScript.is_visible(d, ["dort_kose"]):
			shown.append(str(d["id"]))
	assert(shown.has("dk_kills") and shown.has("any_kills"), "açık harita + genel kontratlar görünür")
	assert(not shown.has("col_kills") and not shown.has("kis_win"), "kilitli haritanın kontratı gizli")


func test_progress_restored_from_backup_is_written_back() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").contains("/paralel_test_"):
		print("atlandı: yalıtılmış kullanıcı klasörü yok")
		return
	ContractsScript.set_path_override("")
	var path: String = ContractsScript.DEFAULT_PATH
	for kills: int in [100, 150]:
		ContractsScript._save({"progress": {"dk_kills": kills}, "done": {}})
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("bozuk")
	f.close()
	var first: int = ContractsScript.progress_of(ContractsScript.load_all(), "dk_kills")
	assert(first == 100, "yedekten okunur: %d" % first)
	var second: int = ContractsScript.progress_of(ContractsScript.load_all(), "dk_kills")
	assert(second == 100, "sonraki açılışta da durur: %d" % second)
	for suffix: String in ["", ".bak", ".bozuk", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
