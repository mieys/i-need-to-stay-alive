extends Node


const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")
const WorkerScript := preload("res://scripts/kale_isci.gd")
const TorchScript := preload("res://scripts/kale_mesale.gd")
const TowerScript := preload("res://scripts/ally_tower.gd")
const FloatingTextScene: PackedScene = preload("res://scenes/floating_text.tscn")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")
const TENT_TEX: Texture2D = preload("res://assets/map/kale_kampi/cadir.png")
const BARRACKS_TEX: Texture2D = preload("res://assets/map/kale_kampi/uretici.png")
const CRATES_TEX: Texture2D = preload("res://assets/map/kale_kampi/depo_sandik.png")
const WOOD_TEX: Texture2D = preload("res://assets/map/kale_kampi/odun.png")
const CART_TEX: Texture2D = preload("res://assets/map/kale_kampi/araba.png")
const GATE_SHUT: Texture2D = preload("res://assets/map/kale_kampi/kapi_kapali.png")
const GATE_OPEN: Texture2D = preload("res://assets/map/kale_kampi/kapi_acik.png")
const ICON_TEX: Texture2D = preload("res://assets/map/kale_kampi/kaynak_ikon.png")

const GROUP := &"kale_kampi_mgr"
const START_WORKERS := 2
const WORKERS_PER_TENT := 2
const MAX_WORKERS := 16
const SHARE_SHIFT: Array[float] = [0.0, -11.0, 11.0]
const WORKER_COST := 20
const WORKER_COST_STEP := 10
const DELIVERY := 15
const TREE_GAIN := 10
const SELL_PACK := 20
const SELL_PRICE := 2
const SYNC_EVERY := 3.0
const SNAP_SECONDS := 0.6
const DEPTH_EVERY := 3
const GATE_NEAR := 44.0
const REACH := {"uretici": 96.0, "depo": 84.0, "araba": 84.0, "cadirlar": 72.0}
const LEAVE_EXTRA := 24.0
const REPAIR_PER_KAYNAK := 100.0
const REBUILD_COST := 80
const HOUSE_HP_PER_KAYNAK := 10.0
const FEET := Vector2(0.0, 12.75)
const ACT_WORKER := 1
const ACT_SOLDIER := 2
const ACT_REPAIR := 3
const ACT_SELL := 4
const ACT_UPGRADE := 5
const MenuScript := preload("res://scripts/us_menusu.gd")
const ReadingUiWatcherScript := preload("res://scripts/reading_ui_watcher.gd")
const OrduScript := preload("res://scripts/kale_ordu.gd")
const LANE_X := 718.0

static var pending: PackedFloat32Array = PackedFloat32Array()

var info: Dictionary = {}
var kaynak: int = 0
var asker_seviye: int = 0
var workers: Array[Node2D] = []
var _pieces: Array = []
var _extras: Array[Node] = []
var _gate: Sprite2D = null
var _sync: float = 0.0
var _menu: CanvasLayer = null


static func get_mgr(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(GROUP) if tree != null else null


static func spawn_for_map(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null or get_mgr(tree) != null:
		return null
	var data: Dictionary = MapProfilesScript.current().get("kamp", {})
	if data.is_empty():
		return null
	var m: Node = (load("res://scripts/kale_kampi.gd") as GDScript).new()
	m.name = "KaleKampi"
	m.set("info", data)
	tree.current_scene.add_child(m)
	m.call("build", tree.current_scene, MapProfilesScript.current().get("mesaleler", []), MapProfilesScript.current().get("bizim_kuleler", []))
	if pending.size() > 0:
		m.call("apply_state", pending, true)
		pending = PackedFloat32Array()
	else:
		for i in START_WORKERS:
			m.call("add_worker", 0.0)
	OrduScript.spawn(tree)
	return m


static func is_authority() -> bool:
	return not NetworkManager.net_active_scene() or NetworkManager.is_host


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_build_ui()


func build(root: Node, torches: Array, towers: Array) -> void:
	for p: Vector2 in info["cadirlar"]:
		_prop(root, "Cadir", TENT_TEX, p, 26.0)
	_prop(root, "AskerUretici", BARRACKS_TEX, info["uretici"], 44.0)
	var depot: Vector2 = info["depo"]
	_prop(root, "DepoSandik", CRATES_TEX, depot + Vector2(-20, 0), 16.0)
	_prop(root, "DepoOdun", WOOD_TEX, depot + Vector2(20, -4), 14.0)
	_prop(root, "SatisArabasi", CART_TEX, info["araba"], 24.0)
	_gate = Sprite2D.new()
	_gate.name = "OrmanKapisi"
	_gate.texture = GATE_SHUT
	_gate.centered = false
	_gate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(_gate)
	_gate.global_position = (info["kapi"] as Vector2) - Vector2(35, 40)
	_sortable(_gate, _gate, 0.0)
	_extras.append(_gate)
	for p: Vector2 in torches:
		var t: Node2D = TorchScript.new()
		t.name = "Mesale_%d_%d" % [int(p.x), int(p.y)]
		t.position = p
		root.add_child(t)
		_sortable(t, t, 0.0)
		_piece(t, p, 5.0, 54.0)
	for i in towers.size():
		var tower: Node2D = TowerScript.new()
		tower.call("setup", i)
		tower.position = towers[i]
		root.add_child(tower)
		_sortable(tower, tower, 0.0)
		_piece(tower, towers[i], 25.0, 93.0)


func _prop(root: Node, label: String, tex: Texture2D, foot: Vector2, radius: float) -> void:
	var s := Sprite2D.new()
	s.name = label
	s.texture = tex
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(s)
	s.global_position = (foot - Vector2(tex.get_width() * 0.5, tex.get_height())).floor()
	_sortable(s, s, float(tex.get_height()))
	_piece(s, foot, tex.get_width() * 0.5, float(tex.get_height()))
	var b := Blocker.new()
	b.name = label + "Engel"
	b.block_radius = radius
	b.position = foot - Vector2(0, radius * 0.6)
	root.add_child(b)
	_extras.append(b)


static func _sortable(node: Node2D, visual: Node2D, foot: float) -> void:
	node.add_to_group("ysort_props")
	node.set_meta("_foot_visual", visual)
	node.set_meta("_foot_local", foot)


func _piece(node: Node2D, foot: Vector2, half: float, height: float) -> void:
	_pieces.append({"node": node, "x": foot.x, "base": foot.y, "top": foot.y - height, "half": half})


func _exit_tree() -> void:
	for p: Dictionary in _pieces:
		if is_instance_valid(p["node"]):
			(p["node"] as Node).queue_free()
	for n: Node in _extras:
		if is_instance_valid(n):
			n.queue_free()
	for w: Node2D in workers:
		if is_instance_valid(w):
			w.queue_free()


func max_workers() -> int:
	if (info.get("cadirlar", []) as Array).is_empty() or (info.get("agaclar", []) as Array).is_empty():
		return 0
	return MAX_WORKERS


static func worker_cost(have: int) -> int:
	return WORKER_COST + WORKER_COST_STEP * maxi(0, have - START_WORKERS)


func paths_for(i: int) -> Array:
	var tents: Array = info["cadirlar"]
	var trees: Array = info["agaclar"]
	@warning_ignore("integer_division")
	var tent: Vector2 = tents[(i / WORKERS_PER_TENT) % tents.size()]
	var tree: Vector2 = trees[i % trees.size()]
	var gate: Vector2 = info["kapi"]
	var lane: float = gate.y + float(i % 3) * 7.0 - 5.0
	@warning_ignore("integer_division")
	var spot := tree + Vector2(SHARE_SHIFT[(i / trees.size()) % SHARE_SHIFT.size()], 11)
	var drop: Vector2 = (info["depo"] as Vector2) + Vector2(-16.0 + float(i % 4) * 14.0, -54.0)
	var door := tent + Vector2(0, 15)
	var first := PackedVector2Array([door, Vector2(LANE_X, door.y + 16.0), Vector2(LANE_X, lane), Vector2(gate.x, lane), Vector2(spot.x, lane), spot])
	var out_p := PackedVector2Array([drop, Vector2(drop.x - 10.0, lane), Vector2(gate.x, lane), Vector2(spot.x, lane), spot])
	var back := PackedVector2Array([spot, Vector2(spot.x, lane), Vector2(gate.x, lane), Vector2(drop.x - 10.0, lane), drop])
	return [first, out_p, back]


func add_worker(at_t: float) -> Node2D:
	if workers.size() >= max_workers():
		return null
	var i: int = workers.size()
	var paths: Array = paths_for(i)
	var w: Node2D = WorkerScript.new()
	w.name = "Isci_%d" % i
	w.call("setup", i % 2, paths[0], paths[1], paths[2], at_t)
	w.set("fells", i < (info["agaclar"] as Array).size())
	get_tree().current_scene.add_child(w)
	_sortable(w, w, 0.0)
	workers.append(w)
	return w


func _process(delta: float) -> void:
	_sort_depth()
	var over: bool = GameManager.is_game_over
	if not over and not GameManager.invasion_pending:
		tick(delta)
	_menu.visible = not over and menu_wanted(_menu.visible)
	if _menu.visible:
		_menu.refresh(kaynak, options())


func tick(delta: float) -> void:
	var open: bool = false
	var gate: Vector2 = info["kapi"]
	for w: Node2D in workers:
		var n: int = int(w.call("advance", delta))
		if n > 0:
			show_gain((info["depo"] as Vector2) + Vector2(0, -50), DELIVERY * n)
			if is_authority():
				kaynak += DELIVERY * n
				_sync = 0.0
		open = open or w.global_position.distance_to(gate) < GATE_NEAR
	if _gate != null:
		_gate.texture = GATE_OPEN if open else GATE_SHUT
	if not is_authority():
		return
	_sync -= delta
	if _sync <= 0.0:
		send_state()


func state() -> PackedFloat32Array:
	var out := PackedFloat32Array([float(kaynak), float(asker_seviye)])
	for w: Node2D in workers:
		out.append(float(w.get("t")))
	return out


func apply_state(data: PackedFloat32Array, force: bool = false) -> void:
	if data.size() < 2 or data.size() - 2 > max_workers():
		return
	kaynak = maxi(0, int(data[0]))
	asker_seviye = clampi(int(data[1]), 0, OrduScript.MAX_LEVEL)
	for k in data.size() - 2:
		var at: float = maxf(0.0, data[k + 2])
		if k >= workers.size():
			add_worker(at)
		elif force or absf(float(workers[k].get("t")) - at) > SNAP_SECONDS:
			workers[k].set("t", at)


func send_state() -> void:
	_sync = SYNC_EVERY
	if not NetworkManager.net_active(self) or not NetworkManager.is_host:
		return
	var data: PackedFloat32Array = state()
	for t: int in NetworkManager.main_rpc_targets():
		NetworkManager._rpc_kamp_state.rpc_id(t, data)


func add_resource(amount: int) -> void:
	if not is_authority() or amount <= 0:
		return
	kaynak += amount
	send_state()


func request(act: int) -> void:
	if is_authority():
		host_request(act)
	elif NetworkManager.net_active(self):
		NetworkManager._rpc_kamp_request.rpc_id(NetworkManager._host_peer_id(), act)


func host_request(act: int) -> bool:
	if not is_authority() or GameManager.is_game_over:
		return false
	match act:
		ACT_WORKER:
			var cost: int = worker_cost(workers.size())
			if kaynak < cost or add_worker(0.0) == null:
				return false
			kaynak -= cost
		ACT_SOLDIER:
			var step: int = OrduScript.upgrade_cost(asker_seviye)
			if step == 0 or kaynak < step:
				return false
			kaynak -= step
			asker_seviye += 1
		ACT_REPAIR:
			var plan: Array = repair_plan(kaynak)
			if plan.is_empty():
				return false
			for job: Dictionary in plan:
				kaynak -= int(job["spend"])
				(job["node"] as Node).call("repair", float(job["spend"]) * float(job["per"]), bool(job["full"]))
			_sync_towers()
		ACT_UPGRADE:
			var t: Node = upgrade_target()
			if t == null or kaynak < int(t.call("upgrade_cost")):
				return false
			kaynak -= int(t.call("upgrade_cost"))
			t.call("upgrade")
			_sync_towers()
		ACT_SELL:
			var n: int = mini(SELL_PACK, kaynak)
			if n <= 0:
				return false
			kaynak -= n
			NetworkManager.host_split_equal_gold(n * SELL_PRICE, info["uretici"] + Vector2(0, -20))
		_:
			return false
	send_state()
	return true


func _sync_towers() -> void:
	var war: Node = get_tree().get_first_node_in_group(&"koridor_savasi")
	if war != null:
		war.set("_sync", 0.0)


func upgrade_target() -> Node:
	var best: Node2D = null
	for t: Node2D in get_tree().get_nodes_in_group(TowerScript.GROUP):
		if int(t.call("upgrade_cost")) == 0:
			continue
		if best == null or int(t.get("level")) < int(best.get("level")) or (t.get("level") == best.get("level") and t.global_position.x > best.global_position.x):
			best = t
	return best


func repair_jobs() -> Array:
	var out: Array = []
	for t: Node in get_tree().get_nodes_in_group(TowerScript.GROUP):
		var lost: float = float(t.get("max_health")) - float(t.get("health"))
		if t.get("is_dead") == true:
			out.append({"node": t, "cost": REBUILD_COST, "per": REPAIR_PER_KAYNAK, "ratio": 0.0, "whole": true})
		elif lost > 0.5:
			out.append({"node": t, "cost": ceili(lost / REPAIR_PER_KAYNAK), "per": REPAIR_PER_KAYNAK, "ratio": float(t.get("health")) / float(t.get("max_health")), "whole": false})
	var house: HouseSiege = HouseSiege.live
	if is_instance_valid(house) and not house.ending and house.hp < HouseSiege.MAX_HP - 0.5:
		out.append({"node": house, "cost": ceili((HouseSiege.MAX_HP - house.hp) / HOUSE_HP_PER_KAYNAK), "per": HOUSE_HP_PER_KAYNAK, "ratio": house.ratio(), "whole": house.collapsed})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ratio"]) < float(b["ratio"]))
	return out


func repair_plan(budget: int) -> Array:
	var out: Array = []
	for job: Dictionary in repair_jobs():
		var cost: int = int(job["cost"])
		if cost > budget and (bool(job["whole"]) or budget <= 0):
			continue
		job["spend"] = mini(cost, budget)
		job["full"] = cost <= budget
		budget -= int(job["spend"])
		out.append(job)
	return out


static func spend_of(plan: Array) -> int:
	return plan.reduce(func(sum: int, job: Dictionary) -> int: return sum + int(job["spend"]), 0)


static func share_of(total: int, people: int) -> int:
	return 0 if total <= 0 else maxi(1, int(floor(float(total) / float(maxi(1, people)))))


func show_gain(at: Vector2, amount: int) -> void:
	var p: Node = _local_player()
	if not (p is Node2D) or (p as Node2D).global_position.distance_to(at) > 420.0:
		return
	var ft: Node2D = FloatingTextScene.instantiate()
	get_tree().current_scene.add_child(ft)
	ft.global_position = at
	ft.call("setup", "+%d" % amount, HT.PRICE)
	var lbl: Label = ft.get("label") as Label
	if lbl != null:
		var icon := Sprite2D.new()
		icon.texture = ICON_TEX
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.scale = Vector2.ONE * 0.5
		icon.position = Vector2(lbl.position.x + lbl.size.x * 0.5 + lbl.get_minimum_size().x * 0.5 + 6.0, lbl.position.y + lbl.get_minimum_size().y * 0.5)
		ft.add_child(icon)


func _sort_depth() -> void:
	if Engine.get_process_frames() % DEPTH_EVERY != 0:
		return
	var chars: Array[Vector4] = DepthOccludersScript.collect_characters(get_tree())
	for p: Dictionary in _pieces:
		if is_instance_valid(p["node"]):
			(p["node"] as CanvasItem).z_index = 2 if _covered(chars, p["x"], p["base"], p["top"], p["half"]) else 0
	for w: Node2D in workers:
		var at: Vector2 = w.global_position
		w.z_index = 2 if _covered(chars, at.x, at.y, at.y - 33.0, 8.0) else 0


static func _covered(chars: Array[Vector4], x: float, base: float, top: float, half: float) -> bool:
	for c: Vector4 in chars:
		if c.y < base and c.y > top and absf(c.x - x) < half + c.z:
			return true
	return false


func _local_player() -> Node:
	return get_tree().get_first_node_in_group("player")


func menu_wanted(open: bool) -> bool:
	var p: Node = _local_player()
	if _input_blocked(p):
		return false
	return in_reach((p as Node2D).global_position, LEAVE_EXTRA if open else 0.0)


func in_reach(body: Vector2, extra: float = 0.0) -> bool:
	var feet: Vector2 = body + FEET + Vector2(0, 20)
	for key: String in REACH:
		var reach: float = float(REACH[key]) + extra
		var spots: Array = info[key] if info[key] is Array else [info[key]]
		for spot: Vector2 in spots:
			if feet.distance_to(spot) < reach:
				return true
	return false


func options() -> Array:
	var out: Array = []
	var full: bool = workers.size() >= max_workers()
	var price: int = worker_cost(workers.size())
	out.append({"title": Loc.t("İşçi al"), "cost": price, "ok": not full and kaynak >= price, "extra": "%d/%d" % [workers.size(), max_workers()]})
	if full:
		out[0]["note"] = Loc.t("Çadırlar dolu")
		out[0].erase("extra")
	var step: int = OrduScript.upgrade_cost(asker_seviye)
	out.append({"title": Loc.t("Asker geliştir"), "cost": step, "ok": step > 0 and kaynak >= step, "extra": Loc.t("Sv%d") % (asker_seviye + 1) if step > 0 else ""})
	if step == 0:
		out[1]["note"] = Loc.t("Son seviye")
	var plan: Array = repair_plan(kaynak)
	var need: int = 0
	for job: Dictionary in repair_jobs():
		need = mini(need, int(job["cost"])) if need > 0 else int(job["cost"])
	out.append({"title": Loc.t("Tamir et"), "cost": need if plan.is_empty() else spend_of(plan), "ok": not plan.is_empty()})
	if need == 0:
		out[2]["note"] = Loc.t("Hepsi sağlam")
	var n: int = mini(SELL_PACK, kaynak) if kaynak > 0 else SELL_PACK
	out.append({"title": Loc.t("Kaynak sat"), "cost": n, "ok": kaynak > 0, "extra": Loc.t("+%d altın") % (n * SELL_PRICE)})
	var t: Node = upgrade_target()
	var fee: int = int(t.call("upgrade_cost")) if t != null else 0
	out.append({"title": Loc.t("Kule geliştir"), "cost": fee, "ok": t != null and kaynak >= fee, "extra": Loc.t("Sv%d") % (int(t.get("level")) + 1) if t != null else ""})
	if t == null:
		var fallen: bool = get_tree().get_nodes_in_group(TowerScript.GROUP).any(func(x: Node) -> bool: return x.get("is_dead") == true)
		out[4]["note"] = Loc.t("Kule yıkık") if fallen else Loc.t("Son seviye")
	return out


func _input_blocked(player: Node) -> bool:
	if not (player is Node2D) or GameManager.is_game_over or GameManager.is_any_blocking_panel_open() or get_tree().paused or HouseSiege.in_house(player):
		return true
	for prop: String in ["is_dead", "is_downed", "is_indoors", "is_chat_typing", "in_limbo"]:
		if player.get(prop) == true:
			return true
	for n: Node in get_tree().get_nodes_in_group(ReadingUiWatcherScript.GROUP):
		if not n.is_queued_for_deletion() and ReadingUiWatcherScript._is_shown(n):
			return true
	return false


func press(act: int) -> void:
	var o: Dictionary = options()[act - 1]
	if bool(o["ok"]):
		request(act)
		return
	match act:
		ACT_WORKER:
			notify("Çadırlar dolu" if workers.size() >= max_workers() else "Yeterli Kaynak yok")
		ACT_SOLDIER:
			notify(str(o["note"]) if o.has("note") else "Yeterli Kaynak yok")
		ACT_REPAIR:
			notify("Hepsi sağlam" if repair_jobs().is_empty() else "Yeterli Kaynak yok")
		ACT_SELL:
			notify("Satılacak Kaynak yok")
		ACT_UPGRADE:
			notify(str(o["note"]) if o.has("note") else "Yeterli Kaynak yok")


func notify(text: String) -> void:
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("_show_notice"):
		main.call("_show_notice", "info", Loc.t(text), "", 1.8)


func _build_ui() -> void:
	_menu = MenuScript.new()
	_menu.name = "UsMenusu"
	_menu.connect("chosen", press)
	add_child(_menu)


class Blocker extends Node2D:
	var block_radius: float = 20.0

	func _ready() -> void:
		add_to_group("move_blockers")

	func block_center() -> Vector2:
		return global_position
