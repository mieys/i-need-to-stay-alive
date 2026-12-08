extends RefCounted


const GameModeScript := preload("res://scripts/pvp/game_mode.gd")

const TEAM_COUNT := 2
const NAMES: Array[String] = ["Mavi", "Kızıl"]
const TITLES: Array[String] = ["MAVİ TAKIM", "KIZIL TAKIM"]

static var by_peer: Dictionary = {}


static func team_of(peer: int) -> int:
	if not GameModeScript.is_pvp():
		return 0
	return int(by_peer.get(peer, 0))


static func local_peer() -> int:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree and (loop as SceneTree).root.multiplayer.has_multiplayer_peer():
		return (loop as SceneTree).root.multiplayer.get_unique_id()
	return 1


static func local_team() -> int:
	return team_of(local_peer())


static func is_ally(a: int, b: int) -> bool:
	return team_of(a) == team_of(b)


static func is_enemy(a: int, b: int) -> bool:
	return not is_ally(a, b)


static func members(team: int) -> Array:
	var out: Array = []
	for p in by_peer:
		if int(by_peer[p]) == team:
			out.append(int(p))
	return out


static func balanced_assign(current: Dictionary, peers: Array) -> Dictionary:
	var out: Dictionary = {}
	var counts: Array[int] = [0, 0]
	for p in peers:
		var pid: int = int(p)
		if current.has(pid):
			var t: int = clampi(int(current[pid]), 0, TEAM_COUNT - 1)
			out[pid] = t
			counts[t] += 1
	for p in peers:
		var pid: int = int(p)
		if out.has(pid):
			continue
		var t: int = 0 if counts[0] <= counts[1] else 1
		out[pid] = t
		counts[t] += 1
	return out


static func team_capacity(room_max: int) -> int:
	return maxi(1, ceili(float(room_max) / float(TEAM_COUNT)))


static func count_in(assign: Dictionary, team: int) -> int:
	var n: int = 0
	for p in assign:
		if int(assign[p]) == team:
			n += 1
	return n


static func try_move(current: Dictionary, peers: Array, peer: int, team: int, capacity: int) -> Dictionary:
	var out: Dictionary = balanced_assign(current, peers)
	if not out.has(peer) or team < 0 or team >= TEAM_COUNT or int(out[peer]) == team:
		return out
	if count_in(out, team) >= capacity:
		return out
	out[peer] = team
	return out


static func start_block_reason(pvp: bool, assign: Dictionary, peers: Array) -> String:
	if not pvp or peers.size() < 2:
		return ""
	var counts: Array[int] = [0, 0]
	for p in peers:
		counts[clampi(int(assign.get(int(p), 0)), 0, TEAM_COUNT - 1)] += 1
	if counts[0] == 0 or counts[1] == 0:
		return "Her iki takımda da en az 1 oyuncu olmalı"
	return ""


static func lobby_start_block() -> String:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return ""
	var nm: Node = (loop as SceneTree).root.get_node_or_null("NetworkManager")
	if nm == null:
		return ""
	return start_block_reason(GameModeScript.is_pvp(), by_peer, (nm.get("lobby_players") as Dictionary).keys())


static func set_all(d: Dictionary) -> void:
	by_peer = {}
	for p in d:
		by_peer[int(p)] = clampi(int(d[p]), 0, TEAM_COUNT - 1)


static func reset() -> void:
	by_peer = {}
