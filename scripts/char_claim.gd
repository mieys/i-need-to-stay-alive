extends RefCounted


const MP := preload("res://scripts/meta_progress.gd")


static func used(players: Dictionary, except_peer: int) -> Dictionary:
	var out: Dictionary = {}
	for pid in players:
		if int(pid) == except_peer:
			continue
		var c: int = int((players[pid] as Dictionary).get("char_id", 0))
		if c > 0:
			out[c] = int(pid)
	return out


static func holder(players: Dictionary, char_id: int, except_peer: int) -> int:
	return int(used(players, except_peer).get(char_id, 0))


static func free_starter(taken: Dictionary, seed_value: int) -> int:
	var pool: Array = (MP.STARTERS[MP.CHAR] as Array).filter(func(id: int) -> bool: return not taken.has(id))
	return int(pool[posmod(seed_value, pool.size())]) if not pool.is_empty() else 1


static func resolve_random(players: Dictionary) -> Dictionary:
	var ids: Array = players.keys()
	ids.sort()
	var taken: Dictionary = used(players, 0)
	var out: Dictionary = {}
	var clashed: Array = []
	for pid in ids:
		var c: int = int((players[pid] as Dictionary).get("char_id", 1))
		if c > 0:
			out[pid] = c
		elif c < 0 and not taken.has(-c):
			out[pid] = -c
			taken[-c] = int(pid)
		else:
			clashed.append(pid)
	for pid in clashed:
		var rolled: int = -int((players[pid] as Dictionary).get("char_id", 0))
		var pick: int = free_starter(taken, rolled + int(pid))
		out[pid] = pick
		taken[pick] = int(pid)
	return out
