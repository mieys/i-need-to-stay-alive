extends RefCounted


const PRUNE_MSEC := 2000
const KEEP_MSEC := 6000

var hits: Dictionary = {}
var cds: Dictionary = {}
var marks: Dictionary = {}
var aoe_times: Array = []
var bombs: Dictionary = {}
var _prune_at: int = 0


func note_hit(t: Node, wk: String, now: int) -> void:
	var id: int = t.get_instance_id()
	var rec: Dictionary = hits.get(id, {})
	rec[wk] = now
	hits[id] = rec
	_maybe_prune(now)


func bomb_add(t: Node, dmg: float) -> void:
	var id: int = t.get_instance_id()
	for k in bombs:
		var rec: Dictionary = bombs[k]
		if int(rec["id"]) == id:
			rec["sum"] = float(rec["sum"]) + dmg
			rec["pos"] = (t as Node2D).global_position


func last_hit(t: Node, wk: String) -> int:
	return int((hits.get(t.get_instance_id(), {}) as Dictionary).get(wk, -1))


func cd_ready(key: String, now: int) -> bool:
	return now >= int(cds.get(key, 0))


func start_cd(key: String, now: int, sec: float) -> void:
	if sec > 0.0:
		cds[key] = now + int(sec * 1000.0)


func crowd_ok(now: int, per_sec: int) -> bool:
	var keep: Array = []
	for t in aoe_times:
		if now - int(t) < 1000:
			keep.append(t)
	aoe_times = keep
	return aoe_times.size() < per_sec


func crowd_note(now: int) -> void:
	aoe_times.append(now)


func mark(t: Node, n: Variant, until: int) -> void:
	var id: int = t.get_instance_id()
	var rec: Dictionary = marks.get(id, {})
	rec[n] = maxi(int(rec.get(n, 0)), until)
	marks[id] = rec


func marked(t: Node, n: Variant, now: int) -> bool:
	if not is_instance_valid(t):
		return false
	return now <= int((marks.get(t.get_instance_id(), {}) as Dictionary).get(n, -1))


var wins: Dictionary = {}


func win_ok(key: String, now: int, win: float, most: int) -> bool:
	var keep: Array = []
	for t in wins.get(key, []):
		if now - int(t) < int(win * 1000.0):
			keep.append(t)
	wins[key] = keep
	return keep.size() < most


func win_note(key: String, now: int) -> void:
	var arr: Array = wins.get(key, [])
	arr.append(now)
	wins[key] = arr


func _maybe_prune(now: int) -> void:
	if now < _prune_at:
		return
	_prune_at = now + PRUNE_MSEC
	for id in hits.keys():
		var newest: int = -1
		for wk in hits[id]:
			newest = maxi(newest, int(hits[id][wk]))
		if now - newest > KEEP_MSEC:
			hits.erase(id)
	for k in cds.keys():
		if int(cds[k]) < now:
			cds.erase(k)
	for id in marks.keys():
		var alive: bool = false
		for n in marks[id]:
			if int(marks[id][n]) >= now:
				alive = true
		if not alive:
			marks.erase(id)
