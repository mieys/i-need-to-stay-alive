extends RefCounted


const TOP_KEYS: Array[String] = ["hp", "max_hp", "s_hp", "s_max", "p_zone", "dead", "weapon_keys"]


static func flatten(state: Dictionary) -> Dictionary:
	var flat: Dictionary = (state.get("extra", {}) as Dictionary).duplicate()
	for k in TOP_KEYS:
		flat["_" + k] = state.get(k)
	return flat


static func diff(old: Dictionary, new: Dictionary) -> Dictionary:
	var d: Dictionary = {}
	for k in new.keys():
		if not old.has(k) or typeof(old[k]) != typeof(new[k]) or old[k] != new[k]:
			d[k] = new[k]
	for k in old.keys():
		if not new.has(k):
			d[k] = null
	return d


static func apply(cache: Dictionary, delta: Dictionary) -> void:
	for k in delta.keys():
		if delta[k] == null:
			cache.erase(k)
		else:
			cache[k] = delta[k]


static func extra_of(cache: Dictionary) -> Dictionary:
	var extra: Dictionary = {}
	for k in cache.keys():
		if not str(k).begins_with("_"):
			var v: Variant = cache[k]
			extra[k] = (v as Array).duplicate(true) if v is Array else ((v as Dictionary).duplicate(true) if v is Dictionary else v)
	return extra
