extends Node

const SilenceLogScript := preload("res://scripts/net/silence_log.gd")
const TEMP_LOG := "user://test_silence_net_log.txt"

var _saved: Dictionary = {}


func _begin() -> void:
	_saved = {"active": NetworkManager.is_multiplayer_active, "host": NetworkManager.is_host, "in_game": NetworkManager._is_game_in_progress,
		"migration": NetworkManager._migration.duplicate(true), "beat": NetworkManager._last_host_msg_msec, "over": GameManager.is_game_over,
		"path": NetworkManager.net_log_path, "log": NetworkManager.silence_log}


func _end() -> void:
	NetworkManager.is_multiplayer_active = _saved.get("active", false)
	NetworkManager.is_host = _saved.get("host", false)
	NetworkManager._is_game_in_progress = _saved.get("in_game", false)
	NetworkManager._migration = _saved.get("migration", {})
	NetworkManager._last_host_msg_msec = _saved.get("beat", 0)
	GameManager.is_game_over = _saved.get("over", false)
	NetworkManager.net_log_path = _saved.get("path", "user://net_log.txt")
	NetworkManager.silence_log = _saved.get("log", NetworkManager.silence_log)
	if FileAccess.file_exists(TEMP_LOG):
		DirAccess.remove_absolute(TEMP_LOG)


func test_window_keeps_only_last_seconds() -> void:
	var l = SilenceLogScript.new()
	l.step(1000, true)
	for i in range(100):
		l.count_send()
	for sec in range(2, 12):
		l.step(sec * 1000, false)
		l.count_send()
	var line: String = l.begin(11000, 4000, false, "x")
	assert(line.contains("hasar mesajı=6 "), "yalnız son 6 sn sayılır: %s" % line)
	assert(line.contains("ulti=kapalı"), "pencereden çıkan ulti sayılmaz: %s" % line)
	assert(line.contains("en uzun kare=1000 ms"), line)


func test_report_has_duration_worst_silence_and_ult() -> void:
	var l = SilenceLogScript.new()
	l.step(1000, true)
	l.step(1100, false)
	var start: String = l.begin(1100, 4000, false, "ping=90 ms")
	assert(l.active and start.contains("sessizlik=4000 ms") and start.contains("ulti=az önce açıktı") and start.contains("ping=90 ms"), start)
	l.track(7500)
	l.track(5000)
	var done: String = l.finish(4600, true)
	assert(not l.active)
	assert(done.contains("bağlantı geri geldi") and done.contains("uyarı 3.5 sn") and done.contains("en uzun sessizlik 7.5 sn"), done)


func test_client_warning_is_written_to_net_log() -> void:
	_begin()
	NetworkManager.net_log_path = TEMP_LOG
	NetworkManager.silence_log = SilenceLogScript.new()
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = false
	NetworkManager._is_game_in_progress = true
	NetworkManager._migration = {}
	GameManager.is_game_over = false
	var now: int = Time.get_ticks_msec()
	NetworkManager._last_host_msg_msec = now
	NetworkManager._process_silence_log(now)
	assert(not NetworkManager.silence_log.active, "sessizlik yokken kayıt yok")
	NetworkManager._last_host_msg_msec = Time.get_ticks_msec() - 6000
	NetworkManager._process_silence_log(Time.get_ticks_msec())
	assert(NetworkManager.silence_log.active, "4 sn üstü sessizlikte kayıt başlar")
	NetworkManager._last_host_msg_msec = Time.get_ticks_msec()
	NetworkManager._process_silence_log(Time.get_ticks_msec())
	assert(not NetworkManager.silence_log.active)
	var text: String = FileAccess.get_file_as_string(TEMP_LOG)
	assert(text.count("!uyarı") == 2, "bir başlangıç bir bitiş: %s" % text)
	assert(text.contains("ping=") and text.contains("fps=") and text.contains("ulti=kapalı") and text.contains("bağlantı geri geldi"), text)
	_end()


func test_host_never_logs_its_own_warning() -> void:
	_begin()
	NetworkManager.net_log_path = TEMP_LOG
	NetworkManager.silence_log = SilenceLogScript.new()
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = true
	NetworkManager._is_game_in_progress = true
	NetworkManager._last_host_msg_msec = Time.get_ticks_msec() - 20000
	NetworkManager._process_silence_log(Time.get_ticks_msec())
	assert(not NetworkManager.silence_log.active)
	assert(not FileAccess.file_exists(TEMP_LOG))
	_end()
