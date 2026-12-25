extends Node
class_name HouseIntro


signal phase_changed(phase: int)

enum Phase { NONE, PEACE, COUNTDOWN, DONE, STORY }

const PEACE_SECONDS := 4.5
const COUNTDOWN_SECONDS := 15.0
const QUAKE_SECONDS := 5.5
const READY_TIMEOUT := 20.0
const AFTER_STORY_PEACE := 2.6
const STORY_ASK_TIMEOUT := 2.5
const STORY_WAIT_LIMIT := 60.0
const STORY_END_LIMIT := 12.0
const FearEmoteScript := preload("res://scripts/fear_emote.gd")
const CameraShakeScript := preload("res://scripts/camera_shake.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const MetaProgressScript := preload("res://scripts/meta_progress.gd")

static var story_override: int = -1
static var story_cast_override: Array[Dictionary] = []

var phase: int = Phase.NONE
var _t: float = 0.0
var _wait_ready: float = 0.0
var _quake_fx_done: bool = false
var _house: Node = null
var _shake_acc: float = 0.0
var _story: StoryDirector = null
var _story_live: bool = false
var _story_asked: bool = false
var _story_ask_t: float = 0.0
var _story_replies: Dictionary = {}
var _story_votes: Dictionary = {}
var _story_over_t: float = -1.0


func _ready() -> void:
	name = "HouseIntro"
	if not NetworkManager.peer_needs_game_catchup.is_connected(_send_catchup):
		NetworkManager.peer_needs_game_catchup.connect(_send_catchup)


func setup(house: Node) -> void:
	_house = house


func is_authority() -> bool:
	return not NetworkManager.net_active(self) or NetworkManager.is_host


func is_active() -> bool:
	return phase == Phase.PEACE or phase == Phase.COUNTDOWN or phase == Phase.STORY


func countdown_elapsed() -> float:
	return _t if phase == Phase.COUNTDOWN else -1.0


func countdown_left() -> float:
	return maxf(0.0, COUNTDOWN_SECONDS - _t) if phase == Phase.COUNTDOWN else 0.0


func begin() -> void:
	GameManager.invasion_pending = true
	if story_possible() and (NetworkManager.net_active(self) or _wants_story()):
		_set_phase(Phase.STORY, 0.0)
		if _wants_story():
			_open_story(NetworkManager.net_active(self))
		return
	_set_phase(Phase.PEACE, 0.0)


func story_possible() -> bool:
	if starts_at_door() or not StoryDirector.has_story():
		return false
	if story_override >= 0:
		return story_override == 1
	var forced: String = OS.get_environment("HIKAYE")
	if forced != "":
		return forced == "1"
	var main: Node = _main()
	if main != null and main.get("showcase") == true:
		return false
	return Engine.get_main_loop().get_script() == null


func _wants_story() -> bool:
	return UISound.story_every_run or not MetaProgressScript.story_seen(GameManager.selected_map)


func get_story() -> StoryDirector:
	return _story if is_instance_valid(_story) else null


func _open_story(waiting: bool) -> void:
	if get_story() != null:
		return
	_story = StoryDirector.new()
	_story.setup(_house)
	_story.finished.connect(_on_story_finished)
	_story.skip_requested.connect(_on_story_skip)
	add_child(_story)
	if waiting or not _story_live:
		_story.cover_now(waiting)


func _story_cast() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not story_cast_override.is_empty():
		return story_cast_override
	if not NetworkManager.net_active(self):
		out.append({"id": GameManager.selected_char_id, "peer": 1})
		return out
	var ids: Array = []
	for pid: Variant in NetworkManager.lobby_players.keys():
		ids.append(int(pid))
	ids.sort()
	for pid: int in ids:
		var info: Dictionary = NetworkManager.lobby_players[pid]
		out.append({"id": int(info.get("char_id", 1)), "peer": pid})
		if out.size() >= 8:
			break
	return out


func _start_story() -> void:
	if _story_live or phase != Phase.STORY:
		return
	_story_live = true
	_open_story(false)
	get_story().begin(_story_cast())


func _close_story() -> void:
	_story_live = false
	_story_over_t = -1.0
	var s: StoryDirector = get_story()
	_story = null
	if s != null:
		s.leave()


func _on_story_finished() -> void:
	MetaProgressScript.mark_story_seen(GameManager.selected_map)
	if phase != Phase.STORY:
		return
	if is_authority():
		_host_advance(Phase.PEACE, PEACE_SECONDS - AFTER_STORY_PEACE)
	else:
		_story_over_t = 0.0


func _on_story_skip() -> void:
	if not NetworkManager.net_active(self):
		get_story().skip()
	elif is_authority():
		_count_vote(multiplayer.get_unique_id())
	else:
		_rpc_story_vote.rpc_id(NetworkManager._host_peer_id())


func _count_vote(pid: int) -> void:
	_story_votes[pid] = true
	_tally_votes()


func _tally_votes() -> void:
	var present: Array[int] = [multiplayer.get_unique_id()]
	for p: Variant in NetworkManager.game_ready_peers():
		present.append(int(p))
	var n: int = 0
	for p: int in present:
		if _story_votes.has(p):
			n += 1
	if n <= 0:
		return
	var s: StoryDirector = get_story()
	if s != null:
		s.set_votes(n, present.size())
	for p: Variant in NetworkManager.game_ready_peers():
		_rpc_story_votes.rpc_id(int(p), n, present.size())
	if n >= present.size() and s != null:
		s.skip()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_story_vote() -> void:
	if is_authority() and phase == Phase.STORY and _story_live:
		_count_vote(multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_story_votes(n: int, needed: int) -> void:
	if not NetworkManager._from_host():
		return
	var s: StoryDirector = get_story()
	if s == null:
		return
	s.set_votes(n, needed)
	if n >= needed:
		s.skip()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_story_ask() -> void:
	if NetworkManager._from_host():
		_rpc_story_reply.rpc_id(NetworkManager._host_peer_id(), _wants_story())


@rpc("any_peer", "call_remote", "reliable")
func _rpc_story_reply(wants: bool) -> void:
	if is_authority():
		_story_replies[multiplayer.get_remote_sender_id()] = wants


@rpc("any_peer", "call_remote", "reliable")
func _rpc_story_start() -> void:
	if NetworkManager._from_host():
		_start_story()


func _process_story(delta: float) -> void:
	if _story_live:
		if _story_over_t >= 0.0:
			_story_over_t += delta
			if is_authority():
				_host_advance(Phase.PEACE, PEACE_SECONDS - AFTER_STORY_PEACE)
			elif _story_over_t > STORY_END_LIMIT:
				_set_phase(Phase.PEACE, 0.0)
		elif not _story_votes.is_empty() and is_authority():
			_story_ask_t -= delta
			if _story_ask_t <= 0.0:
				_story_ask_t = 1.0
				_tally_votes()
		return
	if not NetworkManager.net_active(self):
		_start_story()
		return
	_t += delta
	if not is_authority():
		if _t > STORY_WAIT_LIMIT:
			_set_phase(Phase.PEACE, 0.0)
		return
	if not _all_ready():
		_wait_ready += delta
		if _wait_ready < READY_TIMEOUT:
			return
	var peers: Array = NetworkManager.game_ready_peers()
	if not _story_asked:
		_story_asked = true
		_story_ask_t = 0.0
		for p: Variant in peers:
			_rpc_story_ask.rpc_id(int(p))
	_story_ask_t += delta
	var want: bool = _wants_story()
	for p: Variant in _story_replies:
		want = want or bool(_story_replies[p])
	if not want and _story_replies.size() < peers.size() and _story_ask_t < STORY_ASK_TIMEOUT:
		return
	if not want:
		_host_advance(Phase.PEACE)
		return
	_story_ask_t = 0.0
	for p: Variant in peers:
		_rpc_story_start.rpc_id(int(p))
	_start_story()


func _process(delta: float) -> void:
	if starts_at_door():
		return
	if phase != Phase.DONE and get_tree().get_node_count_in_group(&"loading_overlay") > 0:
		return
	match phase:
		Phase.STORY:
			_process_story(delta)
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


func _host_advance(p: int, elapsed: float = 0.0) -> void:
	_set_phase(p, elapsed)
	if NetworkManager.net_active(self):
		for pid in NetworkManager.game_ready_peers():
			_rpc_phase.rpc_id(int(pid), p, elapsed)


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
	if p != Phase.STORY and (_story_live or get_story() != null):
		_close_story()
	match p:
		Phase.STORY, Phase.PEACE:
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
