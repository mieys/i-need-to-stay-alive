extends Node

## ÖLÜ BAĞLANTI + "YENİDEN BAĞLANIYOR" KATMANI (2026-12-18): link_quality.silent_ms/forgive, NetworkManager.is_reconnecting,
## reconnect_overlay.gd (bulanık katman, ESC menüsü açılabilir kalır). Gerçek kopma iki süreçli oyunla denenir.

const LinkScript := preload("res://scripts/net/link_quality.gd")
const OverlayScript := preload("res://scripts/reconnect_overlay.gd")

var _saved: Dictionary = {}


func _begin() -> void:
	_saved = {"active": NetworkManager.is_multiplayer_active, "host": NetworkManager.is_host, "in_game": NetworkManager._is_game_in_progress,
		"migration": NetworkManager._migration.duplicate(true), "beat": NetworkManager._last_host_msg_msec, "over": GameManager.is_game_over}


func _end() -> void:
	NetworkManager.is_multiplayer_active = _saved.get("active", false)
	NetworkManager.is_host = _saved.get("host", false)
	NetworkManager._is_game_in_progress = _saved.get("in_game", false)
	NetworkManager._migration = _saved.get("migration", {})
	NetworkManager._last_host_msg_msec = _saved.get("beat", 0)
	GameManager.is_game_over = _saved.get("over", false)


func test_silent_ms_counts_from_last_pong_and_ignores_never_answered_peers() -> void:
	var l = LinkScript.new()
	assert(l.silent_ms(5, 10000) == 0, "bilinmeyen peer: 0")
	var seq: int = l.next_ping(5, 1000)
	assert(l.silent_ms(5, 9000) == 0, "hiç cevap vermemiş peer sayılmaz (yeni katılan yükleniyor olabilir)")
	l.on_pong(5, seq, 1000, 1040)
	assert(l.silent_ms(5, 1040) == 0, "cevap anında sessizlik 0")
	assert(l.silent_ms(5, 16040) == 15000, "15 sn sonra 15000 ms: %d" % l.silent_ms(5, 16040))
	var seq2: int = l.next_ping(5, 17000)
	l.on_pong(5, seq2, 17000, 17030)
	assert(l.silent_ms(5, 17030) == 0, "yeni cevap sayacı sıfırlar")


func test_forgive_resets_answered_peers_but_not_unknown_ones() -> void:
	var l = LinkScript.new()
	var s: int = l.next_ping(7, 0)
	l.on_pong(7, s, 0, 20)
	l.next_ping(8, 0)
	l.forgive(50000)
	assert(l.silent_ms(7, 50000) == 0, "yerel takılma sonrası sayaç sıfırlanır")
	assert(l.silent_ms(8, 99999) == 0, "cevap vermemiş peer yine sayılmaz")
	l.forget(7)
	assert(l.silent_ms(7, 99999) == 0, "unutulan peer")


func test_dot_alpha_has_a_bright_head_and_fading_tail() -> void:
	var head: float = OverlayScript.dot_alpha(3, 3.0)
	var tail: float = OverlayScript.dot_alpha(4, 3.0)
	assert(is_equal_approx(head, 1.0), "baş nokta tam parlak: %f" % head)
	assert(tail < 0.2, "baştan hemen ÖNCEKİ değil, hemen SONRAKİ nokta soluk: %f" % tail)
	for i in range(OverlayScript.DOTS):
		var a: float = OverlayScript.dot_alpha(i, 5.0)
		assert(a >= 0.12 and a <= 1.0, "alfa aralığı")


func test_is_reconnecting_only_in_running_multiplayer_game() -> void:
	_begin()
	NetworkManager.is_multiplayer_active = false
	NetworkManager._is_game_in_progress = true
	NetworkManager._migration = {"idx": 0}
	assert(not NetworkManager.is_reconnecting(), "çok oyunculu değilken asla")
	NetworkManager.is_multiplayer_active = true
	NetworkManager._is_game_in_progress = false
	assert(not NetworkManager.is_reconnecting(), "oyun başlamadan asla")
	NetworkManager._is_game_in_progress = true
	assert(NetworkManager.is_reconnecting(), "host devri sürerken yeniden bağlanıyor")
	NetworkManager._migration = {}
	NetworkManager.is_host = true
	assert(not NetworkManager.is_reconnecting(), "host kendi bağlantısı için göstermez")
	_end()


func test_overlay_fades_in_when_reconnecting_and_out_when_not() -> void:
	_begin()
	NetworkManager.is_multiplayer_active = true
	NetworkManager.is_host = false
	NetworkManager._is_game_in_progress = true
	NetworkManager._migration = {"idx": 0}
	GameManager.is_game_over = false
	var o: CanvasLayer = OverlayScript.open(self)
	assert(o.layer < 91, "duraklatma menüsünün (91) ALTINDA kalmalı ki ESC menüsü üstte açılsın: %d" % o.layer)
	assert(o.process_mode == Node.PROCESS_MODE_ALWAYS, "ağaç duraklatılınca da çalışmalı")
	assert(float(o.get("_alpha")) == 0.0, "başta görünmez")
	o._process(1.0)
	assert(float(o.get("_alpha")) == 1.0, "kopuk -> tam görünür")
	assert((o.get("_blur") as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE and (o.get("_board") as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"fare olaylarını yutmaz (menü tıklanabilir kalır)")
	NetworkManager._migration = {}
	NetworkManager._last_host_msg_msec = Time.get_ticks_msec()
	o._process(1.0)
	assert(float(o.get("_alpha")) == 0.0 and not (o.get("_blur") as Control).visible, "bağlantı geri gelince kaybolur")
	o.queue_free()
	_end()
