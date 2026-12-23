extends "res://scripts/enchant_behavior.gd"


const META := "seken_kursun"
const MAX_HITS_PER_ENEMY := 2

var bounces: int = 0
var _stacks: int = 0
var _mag_id: int = 0


func on_reload() -> void:
	_mag_id += 1
	_stacks = 0


func current_bounces() -> int:
	return mini(n("sk_cap", 5), n("sk_start", 1) + _stacks)


func projectile_extra(proj: Node2D, _target: Node2D, is_extra: bool) -> void:
	if proj == null or not ("pierce_count" in proj):
		return
	var reloading: bool = bool(weapon.get("is_reloading"))
	var last: bool = flag("sk_last") and not is_extra and not reloading and int(weapon.get("current_ammo")) == 1
	proj.set_meta(META, {
		"left": current_bounces(), "keep": 1.0 if last else f("sk_keep", 0.6), "last": last,
		"mag": _mag_id if not is_extra and not reloading else -1,
		"base": int(proj.get("pierce_count")), "pct": 1.0, "hits": {},
	})


func hit_extra(t: Node, _dmg: float, is_primary: bool, proj: Node2D) -> void:
	if proj == null or not is_instance_valid(proj) or not proj.has_meta(META):
		return
	var hit_list: Array = proj.get("_hit_bodies")
	if hit_list.is_empty() or hit_list.back() != t:
		return
	var d: Dictionary = proj.get_meta(META)
	if is_primary and int(d["mag"]) == _mag_id:
		_stacks = mini(n("sk_cap", 5), _stacks + 1)
	var counts: Dictionary = d["hits"]
	counts[t.get_instance_id()] = int(counts.get(t.get_instance_id(), 0)) + 1
	var nxt: Node2D = _next_target(t, proj.global_position, hit_list, d) if int(d["left"]) > 0 else null
	if nxt == null:
		d["left"] = 0
		proj.set("pierce_count", int(d["base"]))
		return
	hit_list.erase(nxt)
	d["left"] = int(d["left"]) - 1
	d["pct"] = float(d["pct"]) * float(d["keep"])
	proj.set("pierce_damage_percent", float(d["pct"]))
	proj.set("pierce_count", hit_list.size())
	bounces += 1
	_redirect(proj, nxt)


func _next_target(t: Node, from: Vector2, hit_list: Array, d: Dictionary) -> Node2D:
	var rng: float = f("sk_range", 120.0)
	var fresh: Node = nearest_enemy(from, rng, hit_list)
	if fresh != null or not bool(d["last"]):
		return fresh as Node2D
	var counts: Dictionary = d["hits"]
	var blocked: Array = [t]
	for e in hit_list:
		if is_instance_valid(e) and int(counts.get(e.get_instance_id(), 0)) >= MAX_HITS_PER_ENEMY:
			blocked.append(e)
	return nearest_enemy(from, rng, blocked) as Node2D


func _redirect(proj: Node2D, nxt: Node2D) -> void:
	var dir: Vector2 = (EnemyAim.point(nxt) - proj.global_position).normalized()
	proj.set("direction", dir)
	proj.rotation = dir.angle() + float(weapon.get("ranged_projectile_rotation_offset"))
	for i in range(_homing.size() - 1, -1, -1):
		if not is_instance_valid(_homing[i][0]) or _homing[i][0] == proj:
			_homing.remove_at(i)
	_homing.append([proj, nxt])
	proj.set_meta("home_net_id", int(nxt.get_meta("network_enemy_id", 0)))
	if not NetworkManager.should_throttle("seken_spark", 0.05):
		sprite("bounce_spark", proj.global_position, {"z": 9, "sekme": true})
	weapon.broadcast_projectile_redirect(proj, dir, projectile_look(proj))
