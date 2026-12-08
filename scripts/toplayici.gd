extends RefCounted


const ProjectileRange := preload("res://scripts/projectile_range.gd")
const GameModeScript := preload("res://scripts/pvp/game_mode.gd")
const TeamsScript := preload("res://scripts/pvp/teams.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")

const PULLED_META := &"toplayici_pulled"
const PULL_PEER_META := &"toplayici_peer"
const KILL_TEAM_META := &"kill_team"


static func kill_team_of(killer_peer: int) -> int:
	if not GameModeScript.is_pvp():
		return -1
	return TeamsScript.team_of(killer_peer if killer_peer > 0 else TeamsScript.local_peer())


static func team_allows(orb: Node, collector_team: int) -> bool:
	if not GameModeScript.is_pvp():
		return true
	return int(orb.get_meta(KILL_TEAM_META, -1)) == collector_team


static func pick(tree: SceneTree, center: Vector2, collector_team: int) -> Array:
	var out: Array = []
	if tree == null:
		return out
	for orb: Node in tree.get_nodes_in_group("xp_orbs"):
		if not is_instance_valid(orb) or not (orb is Node2D) or orb.is_queued_for_deletion():
			continue
		if orb.get_meta("network_spawned", false) or orb.get_meta("claimed", false) or orb.get("is_magnetized") == true:
			continue
		if not team_allows(orb, collector_team):
			continue
		out.append(orb)
	return out


static func any_visible(tree: SceneTree, _center: Vector2) -> bool:
	if tree == null:
		return false
	for orb: Node in tree.get_nodes_in_group("xp_orbs"):
		if is_instance_valid(orb) and orb is Node2D and orb.get("is_magnetized") != true and not orb.get_meta("claimed", false):
			return true
	return false


static func apply(orbs: Array, collector_peer: int) -> void:
	var n: int = 0
	var xp: float = 0.0
	for orb in orbs:
		if is_instance_valid(orb) and orb.has_method("attract_to_player"):
			(orb as Node).set_meta(PULLED_META, true)
			(orb as Node).set_meta(PULL_PEER_META, collector_peer)
			orb.call("attract_to_player", collector_peer)
			n += 1
			xp += float(orb.get("xp_value"))
	if n > 0 and (collector_peer < 0 or collector_peer == TeamsScript.local_peer()):
		BalanceLogScript.on_util("s:ruhani_toplayici", "orbs", n)
		BalanceLogScript.on_util("s:ruhani_toplayici", "xp_pulled", int(round(xp)))


static func ids_of(orbs: Array) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for orb in orbs:
		if is_instance_valid(orb):
			var id: int = int((orb as Node).get_meta("drop_network_id", 0))
			if id > 0:
				ids.append(id)
	return ids


static func release(tree: SceneTree, collector_peer: int) -> int:
	var n: int = 0
	if tree == null:
		return n
	for orb: Node in tree.get_nodes_in_group("xp_orbs"):
		if is_instance_valid(orb) and orb.has_meta(PULL_PEER_META) and int(orb.get_meta(PULL_PEER_META)) == collector_peer \
				and orb.has_method("release_pull"):
			orb.call("release_pull")
			n += 1
	return n
