extends RefCounted


const ATTEMPT_WINDOW_SEC := 10.0
const TOTAL_TIMEOUT_SEC := 55.0
const ATTEMPT_WINDOW_ONLINE_SEC := 30.0
const TOTAL_TIMEOUT_ONLINE_SEC := 100.0
const ONLINE_RETRY_SEC := 5.0
const RETRY_INTERVAL_SEC := 1.5
const HOST_SILENCE_LIMIT_MSEC := 12000
const HEARTBEAT_INTERVAL_SEC := 1.0


static func build_roster(players: Dictionary, peer_uid: Dictionary, addr: Dictionary, eos: Dictionary, order: Array, connected: Array) -> Array:
	var by_uid: Dictionary = {}
	for pid in connected:
		var uid: String = str(peer_uid.get(int(pid), ""))
		if uid == "":
			continue
		var info: Dictionary = players.get(int(pid), {})
		by_uid[uid] = {"uid": uid, "peer": int(pid), "name": str(info.get("name", "Oyuncu")), "addr": str(addr.get(int(pid), "")),
			"eos": str(eos.get(int(pid), "")), "char": int(info.get("char_id", 1))}
	var out: Array = []
	for uid in order:
		if by_uid.has(str(uid)):
			out.append(by_uid[str(uid)])
			by_uid.erase(str(uid))
	for uid in by_uid.keys():
		out.append(by_uid[uid])
	return out


static func candidates(roster: Array, lost_uid: String) -> Array:
	var out: Array = []
	for e in roster:
		if str((e as Dictionary).get("uid", "")) != lost_uid:
			out.append(e)
	return out


static func host_uid(roster: Array) -> String:
	return str((roster[0] as Dictionary).get("uid", "")) if not roster.is_empty() else ""


static func index_of(cands: Array, my_uid: String) -> int:
	for i in range(cands.size()):
		if str((cands[i] as Dictionary).get("uid", "")) == my_uid:
			return i
	return -1


static func parse_port(room_code: String, fallback: int = 7777) -> int:
	var idx: int = room_code.rfind(":")
	if idx < 0:
		return fallback
	var tail: String = room_code.substr(idx + 1)
	return int(tail) if tail.is_valid_int() and int(tail) > 0 else fallback


static func usable_addr(addr: String) -> String:
	return addr if addr != "" else "127.0.0.1"
