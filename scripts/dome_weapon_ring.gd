extends Node


const RIM_GAP := 12.0
const RIM_LIFT := 6.0
const CROWN_GAP := 2.0
const CROWN_SPACING := 28.0
const CROWN_MIN_RADIUS := 26.0
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const ENTER_MARGIN := 6.0
const LEAVE_MARGIN := 14.0

var _assigned: Dictionary = {}
var _spin_angle: Dictionary = {}
var _rimmed: Array = []


func _ready() -> void:
	if not PaladinDome.WEAPONS_ON_RIM:
		set_physics_process(false)


static func _slot_angle(index: int, count: int, angle_offset: float) -> float:
	return -PI * 0.5 + TAU * float(index) / float(maxi(count, 1)) + angle_offset


static func crown_radius(count: int) -> float:
	return maxf(CROWN_MIN_RADIUS, float(count) * CROWN_SPACING / TAU)


static func crown_center(center: Vector2, radius: float, count: int) -> Vector2:
	return center + Vector2(0.0, -(radius + CROWN_GAP + crown_radius(count)))


static func rim_point(center: Vector2, radius: float, index: int, count: int, angle_offset: float = 0.0) -> Vector2:
	return aim_point(center, radius, index, count, angle_offset)


static func rim_in_front(center: Vector2, pos: Vector2) -> bool:
	return pos.y >= center.y - RIM_LIFT


static func aim_point(center: Vector2, radius: float, index: int, count: int, angle_offset: float = 0.0) -> Vector2:
	var a: float = _slot_angle(index, count, angle_offset)
	var r: Vector2 = PaladinDome.radii(radius) + Vector2(RIM_GAP, RIM_GAP)
	return center + Vector2(cos(a) * r.x, sin(a) * r.y - RIM_LIFT)


static func rim_outward_angle(radius: float, index: int, count: int, angle_offset: float = 0.0) -> float:
	var a: float = _slot_angle(index, count, angle_offset)
	var r: Vector2 = PaladinDome.radii(radius) + Vector2(RIM_GAP, RIM_GAP)
	return wrapf(Vector2(r.y * cos(a), r.x * sin(a)).angle(), -PI, PI)


func _physics_process(delta: float) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var domes: Array = _find_domes(tree)
	var members: Array = _find_members(tree) if not domes.is_empty() else []
	var new_rimmed: Array = []
	var spinning_ids: Dictionary = {}
	var local_spinner: Node = null
	if not domes.is_empty():
		_assign_members(domes, members)
		for dome: Dictionary in domes:
			var list: Array = dome["members"]
			if list.is_empty():
				continue
			list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["pid"]) < int(b["pid"]))
			var total: int = 0
			var spinner: Node = null
			for m: Dictionary in list:
				total += (m["weapons"] as Array).size()
				var mn: Node = m["node"]
				if spinner == null and mn.has_method("is_talon_salvo") and bool(mn.call("is_talon_salvo")):
					spinner = mn
			var oid: int = (dome["owner"] as Object).get_instance_id()
			var spin: Dictionary = {}
			if spinner != null:
				spinning_ids[oid] = true
				if not spinner.is_in_group("remote_players"):
					local_spinner = spinner
				var spin_mult: float = TalonFormationMath.DOME_SPIN_SPEED_MULT 						* (TalonFormationMath.EVO_SALVO_SPIN_MULT if bool(spinner.call("has_evo", "talon_q2")) else 1.0)
				_spin_angle[oid] = TalonFormationMath.advance_salvo_angle(float(_spin_angle.get(oid, 0.0)), delta, spin_mult)
				spin = {"angle": _spin_angle[oid], "penalty": TalonFormationMath.SALVO_DAMAGE_PENALTY,
					"fire_mult": TalonFormationMath.salvo_fire_mult(bool(spinner.call("has_evo", "talon_q1")), TalonFormationMath.DOME_SPIN_ADVANTAGE)}
			var offset: float = float(spin.get("angle", 0.0))
			var idx: int = 0
			for m: Dictionary in list:
				var positions: Array = []
				var aims: Array = []
				var angles: Array = []
				var fronts: Array = []
				for _w in (m["weapons"] as Array):
					positions.append(rim_point(dome["center"], dome["radius"], idx, total, offset))
					fronts.append(rim_in_front(dome["center"], positions[positions.size() - 1]))
					aims.append(aim_point(dome["center"], dome["radius"], idx, total, offset))
					angles.append(rim_outward_angle(dome["radius"], idx, total, offset) if not spin.is_empty() else null)
					idx += 1
				var member_spin: Dictionary = spin
				if not spin.is_empty() and m["node"] != spinner:
					member_spin = spin.duplicate()
					member_spin["penalty"] = 0.0
				_apply(m, positions, angles, member_spin, aims, fronts)
				new_rimmed.append(m["node"])
	for oid in _spin_angle.keys():
		if not spinning_ids.has(oid):
			_spin_angle.erase(oid)
	var local := tree.get_first_node_in_group("player")
	if local != null and is_instance_valid(local) and "talon_dome_spin" in local:
		var spinning_here: bool = local_spinner == local
		if bool(local.get("talon_dome_spin")) != spinning_here and bool(local.call("is_talon_salvo")):
			local.set("talon_dome_spin", spinning_here)
	for n in _rimmed:
		if is_instance_valid(n) and not new_rimmed.has(n):
			_apply({"node": n, "remote": not n.is_in_group("player"), "weapons": []}, null)
	_rimmed = new_rimmed
	if domes.is_empty():
		_assigned.clear()


func _find_domes(tree: SceneTree) -> Array:
	var out: Array = []
	var local := tree.get_first_node_in_group("player") as Node2D
	if local != null and is_instance_valid(local) and local.get("paladin_zone_active") == true and local.get("is_dead") != true:
		out.append({"owner": local, "center": local.global_position, "radius": float(local.get("paladin_zone_radius")), "members": []})
	for n in tree.get_nodes_in_group("remote_players"):
		var rp := n as Node2D
		if rp != null and is_instance_valid(rp) and rp.get("paladin_zone_active") == true and rp.get("is_dead") != true:
			out.append({"owner": rp, "center": rp.global_position, "radius": float(rp.get("paladin_zone_radius")), "members": []})
	return out


func _find_members(tree: SceneTree) -> Array:
	var out: Array = []
	var local := tree.get_first_node_in_group("player") as Node2D
	if local != null and is_instance_valid(local) and not bool(local.call("dome_rim_blocked")):
		var ws: Array = []
		for w in local.get("owned_weapon_nodes"):
			if is_instance_valid(w) and w.has_method("set_rim_target") and w.get("icon_sprite") != null:
				ws.append(w)
		if not ws.is_empty():
			var my_pid: int = 1
			if NetworkManager.is_multiplayer_active:
				my_pid = tree.get_multiplayer().get_unique_id()
			out.append({"node": local, "pid": my_pid, "remote": false, "weapons": ws})
	for n in tree.get_nodes_in_group("remote_players"):
		var rp := n as Node2D
		if rp == null or not is_instance_valid(rp) or bool(rp.call("dome_rim_blocked")):
			continue
		var icons: Array = []
		for ic in rp.get("_weapon_icons"):
			icons.append(ic)
		if not icons.is_empty():
			out.append({"node": rp, "pid": int(rp.get("peer_id")), "remote": true, "weapons": icons})
	return out


func _assign_members(domes: Array, members: Array) -> void:
	var seen: Dictionary = {}
	for m: Dictionary in members:
		var node := m["node"] as Node2D
		var key: int = node.get_instance_id()
		seen[key] = true
		var chosen: Dictionary = {}
		var prev_owner_id: int = int(_assigned.get(key, 0))
		if prev_owner_id != 0:
			for dome: Dictionary in domes:
				if (dome["owner"] as Object).get_instance_id() == prev_owner_id \
						and PaladinDome.contains(dome["center"], float(dome["radius"]), node.global_position, LEAVE_MARGIN):
					chosen = dome
					break
		if chosen.is_empty():
			var best: float = INF
			for dome: Dictionary in domes:
				var d: float = node.global_position.distance_to(dome["center"])
				if PaladinDome.contains(dome["center"], float(dome["radius"]), node.global_position, -ENTER_MARGIN) and d < best:
					best = d
					chosen = dome
		if chosen.is_empty():
			_assigned.erase(key)
			continue
		_assigned[key] = (chosen["owner"] as Object).get_instance_id()
		(chosen["members"] as Array).append(m)
	for k in _assigned.keys():
		if not seen.has(k):
			_assigned.erase(k)


func _apply(member: Dictionary, positions: Variant, angles: Array = [], spin: Dictionary = {}, aims: Array = [], fronts: Array = []) -> void:
	var node: Node = member["node"]
	if not is_instance_valid(node):
		return
	if bool(member["remote"]):
		node.call("set_dome_rim_targets", positions if positions != null else [], angles if not spin.is_empty() else [], aims if positions != null else [],
				fronts if positions != null else [])
		return
	var ws: Array = member["weapons"]
	if positions == null:
		for w in node.get("owned_weapon_nodes"):
			if is_instance_valid(w) and w.has_method("set_rim_target"):
				w.set_rim_target(null)
		return
	for i in range(ws.size()):
		if is_instance_valid(ws[i]):
			ws[i].set_rim_target(positions[i], aims[i] if i < aims.size() else null, bool(fronts[i]) if i < fronts.size() else true)
			if spin.is_empty():
				ws[i].set_rim_spin(null)
			else:
				ws[i].set_rim_spin(angles[i], float(spin["fire_mult"]), float(spin["penalty"]))
