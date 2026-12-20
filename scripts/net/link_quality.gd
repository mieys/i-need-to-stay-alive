extends RefCounted


const WINDOW := 30
const LOSS_GRACE_MS := 2500
const RTT_ALPHA := 0.2

var _peers: Dictionary = {}
var _seq: int = 0


func reset() -> void:
	_peers.clear()


func forget(pid: int) -> void:
	_peers.erase(pid)


func _rec(pid: int) -> Dictionary:
	if not _peers.has(pid):
		_peers[pid] = {"rtt": -1.0, "jitter": 0.0, "last_rtt": -1.0, "sent": {}, "got": {}, "seq_log": [], "samples": 0, "last_pong": -1}
	return _peers[pid]


func next_ping(pid: int, now_ms: int) -> int:
	_seq = (_seq + 1) & 0x7FFFFFFF
	var r: Dictionary = _rec(pid)
	(r["sent"] as Dictionary)[_seq] = now_ms
	var order: Array = r["seq_log"]
	order.append(_seq)
	while order.size() > WINDOW:
		var old: int = int(order.pop_front())
		(r["sent"] as Dictionary).erase(old)
		(r["got"] as Dictionary).erase(old)
	return _seq


func on_pong(pid: int, seq: int, t_sent: int, now_ms: int) -> void:
	if not _peers.has(pid):
		return
	var r: Dictionary = _peers[pid]
	var sent: Dictionary = r["sent"]
	if not sent.has(seq) or (r["got"] as Dictionary).has(seq) or int(sent[seq]) != t_sent:
		return
	(r["got"] as Dictionary)[seq] = true
	var rtt: float = float(maxi(0, now_ms - t_sent))
	if float(r["rtt"]) < 0.0:
		r["rtt"] = rtt
	else:
		r["rtt"] = lerpf(float(r["rtt"]), rtt, RTT_ALPHA)
	if float(r["last_rtt"]) >= 0.0:
		r["jitter"] = lerpf(float(r["jitter"]), absf(rtt - float(r["last_rtt"])), RTT_ALPHA)
	r["last_rtt"] = rtt
	r["samples"] = int(r["samples"]) + 1
	r["last_pong"] = now_ms


func silent_ms(pid: int, now_ms: int) -> int:
	if not _peers.has(pid):
		return 0
	var last: int = int((_peers[pid] as Dictionary).get("last_pong", -1))
	if last < 0:
		return 0
	return maxi(0, now_ms - last)


func forgive(now_ms: int) -> void:
	for pid in _peers.keys():
		var r: Dictionary = _peers[pid]
		if int(r.get("last_pong", -1)) >= 0:
			r["last_pong"] = now_ms


func stats(pid: int, now_ms: int) -> Dictionary:
	if not _peers.has(pid):
		return {"rtt": -1.0, "jitter": 0.0, "loss": 0.0, "samples": 0}
	var r: Dictionary = _peers[pid]
	var sent: Dictionary = r["sent"]
	var got: Dictionary = r["got"]
	var due: int = 0
	var lost: int = 0
	for seq in sent.keys():
		if now_ms - int(sent[seq]) < LOSS_GRACE_MS:
			continue
		due += 1
		if not got.has(seq):
			lost += 1
	return {"rtt": float(r["rtt"]), "jitter": float(r["jitter"]), "loss": float(lost) / float(due) if due > 0 else 0.0, "samples": int(r["samples"])}


func peers() -> Array:
	return _peers.keys()
