extends Control


const ArtScript: GDScript = preload("res://scripts/boss_bar_art.gd")
const MobileUI := preload("res://scripts/mobile_ui.gd")
const CastleWavesScript: GDScript = preload("res://scripts/castle_waves.gd")

const TOP_Y := 50.0
const PHONE_TOP_Y := 10.0
const REFRESH_SECONDS := 1.0 / 15.0
const FADE_SECONDS := 0.25
const FOCUS_RATIO := 1.25
const FOCUS_SLACK := 120.0
const TRAIL_HOLD := 0.45
const TRAIL_SPEED := 0.55

var scale_px: float = 3.0
var top_y_getter: Callable = Callable()

var _entry: Dictionary = {}
var _signature: String = ""
var _main_id: int = 0
var _timer: float = 0.0
var _shown: bool = false
var _tween: Tween = null
var _trail: float = 0.0
var _trail_hold: float = 0.0
var _trail_id: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale_px = 2.0 if MobileUI.enabled else 3.0
	visible = false
	self_modulate.a = 0.0
	get_viewport().size_changed.connect(_layout)


func get_bottom_y() -> float:
	return position.y + size.y if (_shown and visible) else 0.0


func _process(delta: float) -> void:
	if not _entry.is_empty():
		var hp: float = float(_entry["hp"])
		if _trail > hp:
			var st: Vector2 = trail_step(_trail, hp, _trail_hold, delta)
			_trail = st.x
			_trail_hold = st.y
			queue_redraw()
	_timer += delta
	if _timer < REFRESH_SECONDS:
		return
	_timer = 0.0
	refresh()


static func order_bosses(items: Array, current_id: int) -> Array:
	var sorted: Array = items.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if is_equal_approx(float(a["dist"]), float(b["dist"])):
			return int(a["id"]) < int(b["id"])
		return float(a["dist"]) < float(b["dist"]))
	var ids: Array = []
	for it: Dictionary in sorted:
		ids.append(int(it["id"]))
	if ids.is_empty():
		return ids
	var main_id: int = int(ids[0])
	var nearest: float = float(sorted[0]["dist"])
	for it: Dictionary in sorted:
		if int(it["id"]) == current_id and float(it["dist"]) <= nearest * FOCUS_RATIO + FOCUS_SLACK:
			main_id = current_id
	for it: Dictionary in sorted:
		if bool(it.get("priority", false)):
			main_id = int(it["id"])
			break
	ids.erase(main_id)
	ids.push_front(main_id)
	return ids


func _view_center() -> Vector2:
	var cam: Camera2D = get_viewport().get_camera_2d()
	return cam.get_screen_center_position() if cam else Vector2.ZERO


static func trail_step(trail: float, hp: float, hold: float, delta: float) -> Vector2:
	if trail <= hp:
		return Vector2(hp, 0.0)
	if hold > 0.0:
		return Vector2(trail, maxf(hold - delta, 0.0))
	return Vector2(maxf(hp, trail - TRAIL_SPEED * delta), 0.0)


func _update_trail(id: int, hp: float) -> void:
	if id != _trail_id or _entry.is_empty() or hp >= _trail:
		_trail_id = id
		_trail = hp
		_trail_hold = 0.0
		return
	if hp < float(_entry["hp"]) - 0.00001:
		_trail_hold = TRAIL_HOLD


static func _ratio(value: float, maximum: float) -> float:
	return clampf(value / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0


func refresh() -> void:
	var center: Vector2 = _view_center()
	var items: Array = []
	var by_id: Dictionary = {}
	for b: Node in get_tree().get_nodes_in_group("boss"):
		if not is_instance_valid(b) or b.get("is_dead") == true or float(b.get("max_health")) <= 0.0:
			continue
		var id: int = b.get_instance_id()
		by_id[id] = b
		items.append({"id": id, "dist": (b as Node2D).global_position.distance_to(center),
				"priority": str(b.get_meta("creature_id", "")) == CastleWavesScript.FINAL_BOSS_ID})
	if items.is_empty():
		if _shown:
			_shown = false
			_fade(0.0)
		return
	var order: Array = order_bosses(items, _main_id)
	_main_id = int(order[0])
	var boss: Node = by_id[_main_id]
	if ArtScript.TRIO_IDS.has(str(boss.get_meta("creature_id", ""))):
		_show_entry(_main_id, trio_entry(get_tree().get_nodes_in_group("boss"), _trio_max))
		return
	var e := {
		"name": ArtScript.display_name(str(boss.get_meta("creature_id", ""))),
		"hp": _ratio(float(boss.get("health")), float(boss.get("max_health"))),
		"sh": _ratio(float(boss.get("item_shield_hp")), float(boss.get("item_shield_max"))),
		"hp_text": ArtScript.bar_text(float(boss.get("health")), float(boss.get("max_health"))),
		"sh_text": ArtScript.bar_text(float(boss.get("item_shield_hp")), float(boss.get("item_shield_max"))),
	}
	_show_entry(_main_id, e)


static func trio_entry(nodes: Array, max_memory: Dictionary) -> Dictionary:
	var by_cid: Dictionary = {}
	for b in nodes:
		if is_instance_valid(b) and b.get("is_dead") != true:
			var cid: String = str((b as Node).get_meta("creature_id", ""))
			if ArtScript.TRIO_IDS.has(cid):
				by_cid[cid] = b
	var segs: Array = []
	var hp_sum := 0.0
	var hp_max_sum := 0.0
	var sh_sum := 0.0
	var sh_max_sum := 0.0
	for cid: String in ArtScript.TRIO_IDS:
		var hp := 0.0
		var sh := 0.0
		if by_cid.has(cid):
			var b: Node = by_cid[cid]
			hp = float(b.get("health"))
			sh = float(b.get("item_shield_hp"))
			max_memory[cid] = [float(b.get("max_health")), float(b.get("item_shield_max"))]
		var mx: Array = max_memory.get(cid, [0.0, 0.0])
		segs.append({"hp": _ratio(hp, float(mx[0])), "sh": _ratio(sh, float(mx[1]))})
		hp_sum += maxf(hp, 0.0)
		sh_sum += maxf(sh, 0.0)
		hp_max_sum += float(mx[0])
		sh_max_sum += float(mx[1])
	return {
		"name": ArtScript.TRIO_NAME,
		"hp": _ratio(hp_sum, hp_max_sum),
		"sh": _ratio(sh_sum, sh_max_sum),
		"segs": segs,
		"hp_text": ArtScript.bar_text(hp_sum, hp_max_sum),
		"sh_text": ArtScript.bar_text(sh_sum, sh_max_sum),
	}


var _trio_max: Dictionary = {}


func _show_entry(main_id: int, e: Dictionary) -> void:
	var sig: String = "%s:%d:%d:%s:%s" % [e["name"], int(round(float(e["hp"]) * 1000.0)), int(round(float(e["sh"]) * 1000.0)), e["hp_text"], e["sh_text"]]
	for seg: Dictionary in e.get("segs", []):
		sig += ":%d/%d" % [int(round(float(seg["hp"]) * 1000.0)), int(round(float(seg["sh"]) * 1000.0))]
	_update_trail(main_id, float(e["hp"]))
	if not _shown:
		_shown = true
		visible = true
		_fade(1.0)
	if sig != _signature:
		_signature = sig
		_entry = e
		_layout()
		queue_redraw()


func _fade(to: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "self_modulate:a", to, FADE_SECONDS)
	if to <= 0.0:
		_tween.tween_callback(func() -> void:
			visible = false
			_entry = {}
			_signature = "")


func _layout() -> void:
	var s: float = scale_px
	size = Vector2(float(ArtScript.TOP_W) * s, float(ArtScript.TOP_H) * s)
	var y: float = TOP_Y if scale_px >= 3.0 else PHONE_TOP_Y
	if top_y_getter.is_valid():
		y = float(top_y_getter.call())
	position = Vector2(roundf((get_viewport_rect().size.x - size.x) * 0.5), y)


func _draw() -> void:
	if _entry.is_empty():
		return
	if _entry.has("segs"):
		ArtScript.top_plaque_trio(self, Vector2.ZERO, scale_px, str(_entry["name"]), _entry["segs"], ArtScript.TOP_W,
				str(_entry.get("hp_text", "")), str(_entry.get("sh_text", "")))
		return
	ArtScript.top_plaque(self, Vector2.ZERO, scale_px, str(_entry["name"]), float(_entry["hp"]), float(_entry["sh"]), ArtScript.TOP_W,
			str(_entry.get("hp_text", "")), str(_entry.get("sh_text", "")), _trail)
