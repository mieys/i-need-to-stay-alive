extends Node

## ZORLUK KİLİDİ (2026-12-18, kullanıcı: "rahat kolay normal açık, diğerleri önceki zorluk geçince; her haritanın zorluğu kendine özgü"):
## `difficulty.gd highest_open`, `meta_progress.gd` diff_cleared (harita başına en yüksek bitirilen zorluk), eski kayıt göçü, kilit kaldırma.
## Geçici dosyada (path_override) - gerçek user://meta.cfg'ye DOKUNMAZ.

const DifficultyScript: GDScript = preload("res://scripts/difficulty.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")
const SecureCfgScript: GDScript = preload("res://scripts/security/secure_cfg.gd")

var _tmp: String = ""


func _begin() -> void:
	_tmp = "user://test_diffunlock_%d.cfg" % Time.get_ticks_usec()
	MetaProgressScript.set_path_override(_tmp)
	MetaProgressScript.set_unlock_all(false)


func _end() -> void:
	if _tmp != "" and FileAccess.file_exists(_tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_tmp))
	MetaProgressScript.set_path_override("")
	_tmp = ""


func test_first_three_open_and_each_next_needs_previous_cleared() -> void:
	assert(DifficultyScript.highest_open(-1) == DifficultyScript.NORMAL, "hiç bitirilmedi: Rahat/Kolay/Normal açık")
	assert(DifficultyScript.highest_open(DifficultyScript.RAHAT) == DifficultyScript.NORMAL, "Rahat bitince yeni bir şey açılmaz")
	assert(DifficultyScript.highest_open(DifficultyScript.KOLAY) == DifficultyScript.NORMAL, "Kolay bitince yeni bir şey açılmaz")
	assert(DifficultyScript.highest_open(DifficultyScript.NORMAL) == DifficultyScript.ZOR, "Normal -> Zor")
	assert(DifficultyScript.highest_open(DifficultyScript.ZOR) == DifficultyScript.OLUMCUL, "Zor -> Ölümcül")
	assert(DifficultyScript.highest_open(DifficultyScript.OLUMCUL) == DifficultyScript.CEHENNEM, "Ölümcül -> Cehennem")
	assert(DifficultyScript.highest_open(DifficultyScript.CEHENNEM) == DifficultyScript.CEHENNEM, "Cehennem tavan")


func test_progress_is_per_map() -> void:
	_begin()
	if MetaProgressScript._all_unlocked():
		_end()
		return
	assert(MetaProgressScript.highest_open_difficulty("ana") == DifficultyScript.NORMAL, "başta Normal'e kadar")
	MetaProgressScript.mark_difficulty_cleared("ana", DifficultyScript.NORMAL)
	assert(MetaProgressScript.highest_open_difficulty("ana") == DifficultyScript.ZOR, "ana: Normal bitti -> Zor açık")
	assert(MetaProgressScript.highest_open_difficulty("col_ada") == DifficultyScript.NORMAL, "başka harita etkilenmez")
	MetaProgressScript.mark_difficulty_cleared("col_ada", DifficultyScript.RAHAT)
	assert(MetaProgressScript.highest_open_difficulty("col_ada") == DifficultyScript.NORMAL, "Rahat bitirmek kilit açmaz")
	MetaProgressScript.mark_difficulty_cleared("ana", DifficultyScript.KOLAY)
	assert(MetaProgressScript.best_difficulty_cleared("ana") == DifficultyScript.NORMAL, "daha düşük zorluk rekoru düşürmez")
	MetaProgressScript.mark_difficulty_cleared("ana", DifficultyScript.CEHENNEM)
	assert(MetaProgressScript.highest_open_difficulty("ana") == DifficultyScript.CEHENNEM, "tavan")
	_end()


func test_progress_survives_save_and_reload() -> void:
	_begin()
	if MetaProgressScript._all_unlocked():
		_end()
		return
	MetaProgressScript.mark_difficulty_cleared("bataklik_ada", DifficultyScript.ZOR)
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaProgressScript.best_difficulty_cleared("bataklik_ada") == DifficultyScript.ZOR, "diskten geri okundu")
	assert(MetaProgressScript.highest_open_difficulty("bataklik_ada") == DifficultyScript.OLUMCUL, "Ölümcül açık")
	assert(MetaProgressScript.best_difficulty_cleared("ana") == -1, "bitirilmeyen harita -1")
	_end()


func test_old_cleared_maps_count_as_normal_cleared_once() -> void:
	_begin()
	if MetaProgressScript._all_unlocked():
		_end()
		return
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "shards", 0)
	cfg.set_value("maps", "cleared", ["dort_kose"])
	SecureCfgScript.save_cfg(cfg, _tmp, "meta", false)
	MetaProgressScript.set_path_override(_tmp)
	assert(MetaProgressScript.best_difficulty_cleared("dort_kose") == DifficultyScript.NORMAL, "eski kayıttaki bitmiş harita Normal sayılır: %d" % MetaProgressScript.best_difficulty_cleared("dort_kose"))
	assert(MetaProgressScript.highest_open_difficulty("dort_kose") == DifficultyScript.ZOR, "Zor açık")
	assert(MetaProgressScript.best_difficulty_cleared("ana") == -1, "bitmemiş harita göçmez")
	_end()


func test_unlock_all_opens_every_difficulty() -> void:
	_begin()
	MetaProgressScript.set_unlock_all(true)
	assert(MetaProgressScript.highest_open_difficulty("ana") == DifficultyScript.COUNT - 1, "kilit açık modunda hepsi açık")
	MetaProgressScript.set_unlock_all(false)
	_end()


const ScreenScript: GDScript = preload("res://scripts/world_map_screen.gd")


func test_selector_stops_at_open_level_and_each_map_remembers_its_own() -> void:
	_begin()
	MetaProgressScript.set_unlock_all(false)
	if MetaProgressScript._all_unlocked():
		_end()
		return
	MetaProgressScript.mark_map_cleared("dort_kose")
	MetaProgressScript.mark_difficulty_cleared("dort_kose", DifficultyScript.NORMAL)
	ScreenScript._picked.clear()
	GameManager.difficulty = DifficultyScript.DEFAULT
	var s: Control = ScreenScript.new()
	add_child(s)
	await get_tree().process_frame
	var more: Button = s.find_child("DifficultyMore", true, false)
	var less: Button = s.find_child("DifficultyLess", true, false)
	var hint: Label = s.find_child("DifficultyHint", true, false)
	assert(more != null and less != null and hint != null, "seçici düğmeleri + ipucu var")
	s.call("_select", "dort_kose", false)
	assert(GameManager.difficulty == DifficultyScript.NORMAL, "başlangıç Normal")
	s.call("_step_difficulty", 1)
	assert(GameManager.difficulty == DifficultyScript.ZOR, "Normal bitti -> Zor seçilebilir: diff=%d sel=%s open=%d best=%d" % [GameManager.difficulty, s.call("get_pick"), s.call("_open_difficulty"), MetaProgressScript.best_difficulty_cleared("dort_kose")])
	assert(more.disabled and hint.visible, "Zor'da > kapalı, sıradaki Ölümcül ipucu görünür")
	s.call("_step_difficulty", 1)
	assert(GameManager.difficulty == DifficultyScript.ZOR, "Ölümcül'e geçilemez")
	s.call("_step_difficulty", -5)
	assert(GameManager.difficulty == DifficultyScript.RAHAT and less.disabled, "alt sınır Rahat")
	s.call("_step_difficulty", 1)
	s.call("_step_difficulty", 1)
	s.call("_step_difficulty", 1)
	GameManager.difficulty = DifficultyScript.ZOR
	s.call("_select", "col_ada", false)
	assert(GameManager.difficulty == DifficultyScript.NORMAL, "çöl: kendi seçimi (varsayılan Normal), Zor oraya taşınmaz: %d" % GameManager.difficulty)
	s.queue_free()
	GameManager.difficulty = DifficultyScript.DEFAULT
	ScreenScript._picked.clear()
	_end()
