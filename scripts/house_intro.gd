extends Node
class_name HouseIntro


signal phase_changed(phase: int)

enum Phase { NONE, PEACE, COUNTDOWN, DONE }

const PEACE_SECONDS := 4.5
const COUNTDOWN_SECONDS := 15.0
const QUAKE_SECONDS := 5.5
const READY_TIMEOUT := 20.0
const FearEmoteScript := preload("res://scripts/fear_emote.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")

var phase: int = Phase.NONE
var _t: float = 0.0
var _wait_ready: float = 0.0
var _quake_fx_done: bool = false
var _house: Node = null
var _shake_acc: float = 0.0


func _ready() -> void:
	name = "HouseIntro"
	if not NetworkManager.peer_needs_game_catchup.is_connected(_send_catchup):
		NetworkManager.peer_needs_game_catchup.connect(_send_catchup)


func setup(house: Node) -> void:
	_house = house


func is_authority() -> bool:
	return not NetworkManager.net_active(self) or NetworkManager.is_host


func is_active() -> bool:
	return phase == Phase.PEACE or phase == Phase.COUNTDOWN


func countdown_elapsed() -> float:
	return _t if phase == Phase.COUNTDOWN else -1.0


func countdown_left() -> float:
	return maxf(0.0, COUNTDOWN_SECONDS - _t) if phase == Phase.COUNTDOWN else 0.0


func begin() -> void:
	GameManager.invasion_pending = true
	_set_phase(Phase.PEACE, 0.0)


func _process(delta: float) -> void:
	if starts_at_door():
		return
	if phase != Phase.DONE and get_tree().get_node_count_in_group(&"loading_overlay") > 0:
		return
	match phase:
		Phase.PEACE:
			if is_authority() and NetworkManager.net_active(self) and not _all_ready():
				_wait_ready += delta
				if _wait_ready < READY_TIMEOUT:
					return
			_t += delta
			if is_authority() and _t >= PEACE_SECONDS:
				_host_advance(Phase.COUNTDOWN)
		Phase.COUNTDOWN:
			_t += delta
			_tick_quake(delta)
			if _t >= COUNTDOWN_SECONDS:
				if is_authority():
					_host_advance(Phase.DONE)
				elif _t >= COUNTDOWN_SECONDS + 3.0:
					_set_phase(Phase.DONE, 0.0)


func starts_at_door() -> bool:
	return MapProfilesScript.castle_mode()


func note_player_left() -> void:
	if phase != Phase.PEACE or not starts_at_door():
		return
	if is_authority():
		_host_advance(Phase.DONE)
	else:
		_rpc_left_house.rpc_id(NetworkManager._host_peer_id())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_left_house() -> void:
	if is_authority():
		note_player_left()


func _all_ready() -> bool:
	var expected: int = maxi(0, NetworkManager.lobby_players.size() - 1)
	return NetworkManager.game_ready_peers().size() >= expected


func _host_advance(p: int) -> void:
	_set_phase(p, 0.0)
	if NetworkManager.net_active(self):
		for pid in NetworkManager.game_ready_peers():
			_rpc_phase.rpc_id(int(pid), p, 0.0)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_phase(p: int, elapsed: float) -> void:
	if not NetworkManager._from_host():
		return
	if p == phase and absf(elapsed - _t) < 1.0:
		return
	_set_phase(p, elapsed)


func _set_phase(p: int, elapsed: float) -> void:
	var changed: bool = p != phase
	phase = p
	_t = elapsed
	match p:
		Phase.PEACE:
			GameManager.invasion_pending = true
		Phase.COUNTDOWN:
			GameManager.invasion_pending = true
			if changed:
				_start_countdown(elapsed)
		Phase.DONE:
			GameManager.invasion_pending = false
	if changed:
		phase_changed.emit(p)


func _start_countdown(elapsed: float) -> void:
	_quake_fx_done = false
	var main: Node = _main()
	var left: float = maxf(0.0, COUNTDOWN_SECONDS - elapsed)
	if main != null and main.has_method("_show_banner_notice"):
		main.call("_show_banner_notice", "fail", "ADAYA CANAVARLAR SALDIRIYOR!",
				"Yaratıklar kıyıya vurdu - evden çık ve savaşa hazırlan!", 5.0)
	if main != null and main.has_method("_show_notice"):
		main.call("_show_notice", "warn", "CANAVARLAR GELİYOR", "Saldırı başlıyor", left, left)
	if elapsed < QUAKE_SECONDS:
		_start_quake()


func _start_quake() -> void:
	if _quake_fx_done:
		return
	_quake_fx_done = true
	_shake_acc = 0.0
	CameraShakeScript.add(0.55)
	var fx: Node = _house.call("get_damage_fx") if _house != null and _house.has_method("get_damage_fx") else null
	if fx != null:
		fx.call("quake", QUAKE_SECONDS)
	_show_fear_emotes()


func _tick_quake(delta: float) -> void:
	if _t > QUAKE_SECONDS:
		return
	_shake_acc -= delta
	if _shake_acc <= 0.0:
		_shake_acc = 0.25
		var k: float = 1.0 - _t / QUAKE_SECONDS
		if CameraShakeScript.trauma < 0.5 * k:
			CameraShakeScript.add(0.18 * k + 0.04)


func _show_fear_emotes() -> void:
	if not is_inside_tree():
		return
	var i: int = 0
	for p: Node2D in NpcActor.live_players(get_tree()):
		var pid: int = int(p.get("peer_id")) if p.get("peer_id") != null else 0
		if p.is_in_group("player"):
			pid = multiplayer.get_unique_id() if NetworkManager.net_active(self) else 1
		if FearEmoteScript.picks_peer(pid):
			FearEmoteScript.show_on(p, FearEmoteScript.kind_for(pid), 3.2, 0.25 + 0.35 * float(i % 3))
		i += 1
	var granny: Node2D = _house.call("get_babaanne") if _house != null and _house.has_method("get_babaanne") else null
	if is_instance_valid(granny):
		FearEmoteScript.show_on(granny, FearEmoteScript.KIND_FACE, 3.0, 0.1)


func _main() -> Node:
	if _house != null and is_instance_valid(_house) and _house.get_parent() != null:
		return _house.get_parent()
	return null


func _send_catchup(peer_id: int) -> void:
	if not is_inside_tree() or not NetworkManager.is_host:
		return
	_rpc_phase.rpc_id(peer_id, phase if phase != Phase.NONE else Phase.DONE, _t)
