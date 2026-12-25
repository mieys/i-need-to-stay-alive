extends Node2D

const HouseInteriorScript := preload("res://scripts/house_interior.gd")
const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")
const DepthOccludersScript := preload("res://scripts/depth_occluders.gd")
const LOGO_TEX: Texture2D = preload("res://assets/ui/ana_menu/logo_potpourri_yazi.png")

const TALON := 1
const OAKLEY := 2
const MATTHEW := 3
const LYRA := 4
const FELIX := 5
const ALDRIC := 7
const ELARA := 8

@export_range(0.0, 1.0) var karanlik: float = 0.0
@export var babaanne_saati: float = 355.0
@export var kamera_zoom: float = 0.0
@export var kamera_merkez: Vector2 = Vector2(281.0, 168.0)
@export var kovalama_hizi: float = 48.0
@export var yurume_hizi: float = 30.0
@export var babaanne_konussun: bool = false
@export var ortam_rengi: Color = Color(1.08, 1.05, 1.02)
@export_range(0.0, 1.0) var isik_carpani: float = 0.6
@export_range(0.0, 1.0) var logo_renk_gucu: float = 1.0
@export var logo_goster: bool = true
@export_range(0.0, 1.0) var logo_yukseklik: float = 0.35
@export_range(1.0, 12.0, 1.0) var logo_boyu: float = 9.0
@export_range(0.0, 1.0) var logo_golge: float = 0.62
@export_range(1.0, 1.6) var logo_parlaklik: float = 1.22
@export var logo_gecikme: float = 2.0
@export var logo_belirme: float = 1.2

const HOUSE_SCENE := "res://scenes/ev_ici_baked_d.tscn"
const KOLTUK_KARO := Rect2i(21, 8, 7, 3)
const POST_KARO := Rect2i(22, 8, 5, 5)
const KAPI_HALISI := Rect2i(23, 13, 3, 1)
const YEMEK_HALISI_UCU := Vector2i(22, 12)
const VIEW_HEIGHT := 240.0
const ROOM := Rect2(16.0, 48.0, 512.0, 240.0)
const WASH_STOPS: Array[Color] = [
	Color(1.0, 0.90, 0.89), Color(1.0, 0.95, 0.89), Color(0.98, 0.99, 0.92),
	Color(0.90, 0.97, 0.97), Color(0.88, 0.92, 1.0), Color(0.92, 0.87, 1.0),
]
const BACK_COLOR := Color("1c1826")

const ARENA := Rect2(273.0, 130.0, 227.0, 150.0)
const OBSTACLES: Array[Rect2] = [
	Rect2(284.0, 196.0, 48.0, 32.0),
	Rect2(426.0, 242.0, 27.0, 20.0),
	Rect2(341.0, 160.0, 16.0, 26.0),
	Rect2(428.0, 160.0, 16.0, 26.0),
	Rect2(494.0, 222.0, 20.0, 28.0),
	Rect2(490.0, 196.0, 14.0, 9.0),
]
const NODES := {
	"masa_sol_ust": Vector2(278.0, 186.0), "masa_sol_alt": Vector2(278.0, 240.0),
	"masa_sag_alt": Vector2(344.0, 246.0), "masa_sag_ust": Vector2(348.0, 199.0),
	"post_bas": Vector2(412.0, 212.0), "kapi": Vector2(412.0, 264.0),
	"kasa_alt": Vector2(440.0, 269.0), "kasa_sag": Vector2(470.0, 258.0), "kasa_ust": Vector2(466.0, 226.0),
	"lamba": Vector2(468.0, 188.0), "sag_ust": Vector2(462.0, 153.0), "post_ust": Vector2(411.0, 154.0),
	"sol_ust": Vector2(318.0, 154.0),
}
const EDGES: Array[Array] = [
	["masa_sol_ust", "masa_sol_alt"], ["masa_sol_alt", "masa_sag_alt"], ["masa_sag_alt", "masa_sag_ust"],
	["masa_sag_ust", "masa_sol_ust"], ["masa_sag_ust", "post_bas"], ["masa_sag_alt", "post_bas"], ["masa_sag_alt", "kapi"],
	["post_bas", "kapi"], ["kapi", "kasa_alt"], ["kasa_alt", "kasa_sag"], ["kasa_sag", "kasa_ust"], ["kasa_ust", "post_bas"],
	["kasa_ust", "lamba"], ["lamba", "sag_ust"], ["post_bas", "lamba"], ["sag_ust", "post_ust"], ["post_ust", "post_bas"],
	["post_ust", "sol_ust"], ["sol_ust", "masa_sol_ust"],
]
const KASA_ALT_KARO := Vector2i(27, 16)
const LOGO_ALTI: Array[String] = ["sol_ust"]
const SALON_KARO := Rect2i(17, 8, 15, 9)
const MASA_TABAN := 232.0
const NODE_JITTER := 4.0
const NODE_ARRIVE := 8.0
const TURN_RATE := 8.0
const GOLGE_KOD := "shader_type canvas_item;
render_mode unshaded;
uniform vec2 boy;
uniform float yumusak;
uniform vec4 renk : source_color;
void fragment() {
	vec2 q = abs(UV - 0.5) * boy - (boy * 0.5 - vec2(yumusak));
	float d = length(max(q, vec2(0.0))) / yumusak;
	COLOR = vec4(renk.rgb, renk.a * (1.0 - smoothstep(0.0, 1.0, d)));
}"
const BODY_PAD := 6.0
const REACT_DELAY := 0.9
const TRAIL_KEEP := 2.0
const GRID_STEP := 4.0

const DOG_FRAMES := "res://assets/pets/dog/dog_frames.tres"
const DOG_SHADOW := Vector2(10.5, 3.6)
const DOG_SHADOW_Y := 9.5
const ACTOR_FEET_Y := 15.0
const DOG_SPEED := 62.0
const DOG_ACCEL := 180.0
const DOG_TURN_HOLD := 0.18

const SEAT_LIFT := Vector2(0.0, -8.0)
const SEAT_BASE := 183.0
const TALON_START := Vector2(456.0, 126.0)
const TALON_FIRE := Vector2(410.0, 116.0)
const LYRA_SPOT := Vector2(476.0, 119.0)
const MATTHEW_START := Vector2(412.0, 264.0)
const FELIX_START := Vector2(369.0, 255.0)
const OAKLEY_PREP := Vector2(125.0, 230.0)
const OAKLEY_POT := Vector2(77.0, 212.0)
const OAKLEY_PATH: Array[Vector2] = [Vector2(118.0, 240.0), Vector2(80.0, 240.0)]

var house: HouseInterior = null
var inner: Node2D = null
var _house_scene: PackedScene = null
var _family: Node2D = null
var _light: CozyEvLight = null
var _logo: Control = null
var _walk_cells: Dictionary = {}
var _grid: AStarGrid2D = null
var _log: bool = OS.get_environment("FRAGMAN_LOG") == "1"
var _gap_min: float = INF
var _bad: Array[int] = [0, 0, 0]
var _moved: Array[float] = [0.0, 0.0]
var _matthew: Node2D = null
var _felix: Node2D = null
var _dog: Node2D = null
var _m_node: String = "kapi"
var _m_prev: String = "masa_sag_alt"
var _m_target: Vector2 = MATTHEW_START
var _m_dir: Vector2 = Vector2.RIGHT
var _node_seen: Dictionary = {}
var _trail: Array = []
var _dog_vel: Vector2 = Vector2.ZERO
var _dog_running: bool = false
var _dog_dir: String = "down"
var _dog_dir_t: float = 0.0
var _dog_mode_t: float = 0.0
var _dog_mode: int = 0
var _dog_side: float = 1.0
var _t: float = 0.0


func _ready() -> void:
	var seed_env: String = OS.get_environment("FRAGMAN_SEED")
	if seed_env != "":
		seed(int(seed_env))
	var logo_env: String = OS.get_environment("FRAGMAN_LOGO")
	if logo_env != "":
		logo_goster = logo_env == "1"
	_adjust_salon()
	house = HouseInteriorScript.new()
	add_child(house)
	if house.layout_id != "d":
		push_warning("ev_aile: yerlesim 'd' bekleniyor, gelen '%s'" % house.layout_id)
	inner = house._interior_instance
	inner.visible = true
	_walk_cells = house.walkable_cells()
	_walk_cells[KASA_ALT_KARO] = true
	_build_grid()
	var siege: Node = house.get_siege()
	if siege != null:
		siege.process_mode = Node.PROCESS_MODE_DISABLED
	_light = house.get_light()
	if _light != null:
		_light.clock_override = _time_for_darkness(karanlik)
	process_priority = 100
	_setup_camera()
	_setup_colors()
	_setup_logo()
	_family = Node2D.new()
	_family.name = "Aile"
	_family.y_sort_enabled = true
	_family.z_index = 1
	inner.add_child(_family)
	_sort_furniture()
	_place_family()
	_setup_babaanne.call_deferred()


func _adjust_salon() -> void:
	var root: Node = (load(HOUSE_SCENE) as PackedScene).instantiate()
	var rugs: TileMapLayer = root.get_node("Eşya alt")
	rugs.erase_cell(YEMEK_HALISI_UCU)
	_lift(rugs, KAPI_HALISI, -1)
	_lift(rugs, POST_KARO, -1)
	_lift(root.get_node("ekstra"), KOLTUK_KARO, -1)
	_house_scene = PackedScene.new()
	_house_scene.pack(root)
	root.free()
	_house_scene.take_over_path(HOUSE_SCENE)


func _lift(layer: TileMapLayer, area: Rect2i, up: int) -> void:
	var moved: Array = []
	for cell: Vector2i in layer.get_used_cells():
		if area.has_point(cell):
			moved.append([cell, layer.get_cell_source_id(cell), layer.get_cell_atlas_coords(cell), layer.get_cell_alternative_tile(cell)])
	for m: Array in moved:
		layer.erase_cell(m[0])
	for m: Array in moved:
		layer.set_cell((m[0] as Vector2i) - Vector2i(0, up), m[1], m[2], m[3])


func _time_for_darkness(k: float) -> float:
	if k <= 0.001:
		return 60.0
	var best_t: float = AtmosphereMath.DUSK_END
	var best_d: float = INF
	var t: float = AtmosphereMath.DAY_END - 60.0
	while t <= AtmosphereMath.DUSK_END:
		var d: float = absf(AtmosphereMath.darkness(t) - k)
		if d < best_d:
			best_d = d
			best_t = t
		t += 0.5
	return best_t


func _setup_camera() -> void:
	var cam := Camera2D.new()
	cam.name = "FragmanKamera"
	add_child(cam)
	cam.global_position = inner.global_position + kamera_merkez
	var z: float = kamera_zoom
	if z <= 0.0:
		var vs: Vector2 = get_viewport().get_visible_rect().size
		z = vs.y / VIEW_HEIGHT
	cam.zoom = Vector2(z, z)
	cam.make_current()


func _unshaded(blend: CanvasItemMaterial.BlendMode) -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mat.blend_mode = blend
	return mat


func _strip(stops: Array[Color], rect: Rect2, blend: CanvasItemMaterial.BlendMode) -> TextureRect:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	var offs := PackedFloat32Array()
	for i in stops.size():
		offs.append(float(i) / float(stops.size() - 1))
	g.offsets = offs
	g.colors = PackedColorArray(stops)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 512
	tex.height = 1
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _unshaded(blend)
	r.position = rect.position
	r.size = rect.size
	return r


func _setup_colors() -> void:
	var back := ColorRect.new()
	back.name = "LogoZemin"
	back.color = BACK_COLOR
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.material = _unshaded(CanvasItemMaterial.BLEND_MODE_MIX)
	back.position = Vector2(-1000.0, -1000.0)
	back.size = Vector2(2600.0, 2400.0)
	inner.add_child(back)
	inner.move_child(back, 1)
	var tint: Array[Color] = []
	for c: Color in WASH_STOPS:
		tint.append(Color.WHITE.lerp(c, logo_renk_gucu))
	var wash: TextureRect = _strip(tint, ROOM, CanvasItemMaterial.BLEND_MODE_MUL)
	wash.name = "LogoRenk"
	wash.z_index = 20
	inner.add_child(wash)


func _setup_logo() -> void:
	if not logo_goster:
		return
	var layer := CanvasLayer.new()
	layer.name = "LogoKatmani"
	layer.layer = 50
	add_child(layer)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var k: float = maxf(1.0, roundf(vs.x * logo_boyu / 1920.0))
	_logo = Control.new()
	_logo.name = "Logo"
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_logo)
	var used: Rect2i = LOGO_TEX.get_image().get_used_rect()
	_logo.add_child(_logo_shade(Rect2(Vector2(used.position) * k, Vector2(used.size) * k)))
	var s := Sprite2D.new()
	s.texture = LOGO_TEX
	s.self_modulate = Color(logo_parlaklik, logo_parlaklik, logo_parlaklik)
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(k, k)
	_logo.add_child(s)
	_logo.position = Vector2(roundf((vs.x - used.size.x * k) * 0.5) - used.position.x * k, roundf(vs.y * logo_yukseklik - used.size.y * k * 0.5) - used.position.y * k)
	_logo.modulate.a = 0.0


func _logo_shade(rect: Rect2) -> ColorRect:
	var soft: float = rect.size.y * 0.45
	var box: Rect2 = rect.grow(soft * 0.85)
	var sh := Shader.new()
	sh.code = GOLGE_KOD
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("boy", box.size)
	mat.set_shader_parameter("yumusak", soft)
	mat.set_shader_parameter("renk", Color(BACK_COLOR, logo_golge))
	var s := ColorRect.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.material = mat
	s.position = box.position
	s.size = box.size
	return s


func _setup_babaanne() -> void:
	var bab: BabaanneNpc = house.get_babaanne()
	if bab == null:
		return
	var baby: BebekNpc = house.get_bebek()
	if baby != null:
		bab.release_baby()
		bab.baby = null
		baby.queue_free()
	bab._clock_override = babaanne_saati
	bab._switch_activity(bab.current_activity(), true)
	if not babaanne_konussun:
		bab._since_said = -INF
		bab.set("_mutter_cd", INF)


func _actor(char_id: int, clip: String, feet: Vector2, speed: float = 1.0, shadow: bool = true) -> Node2D:
	var def: Dictionary = Characters.get_def(char_id)
	var root := Node2D.new()
	root.name = String(def.get("name", "Karakter"))
	root.scale = Vector2(0.5, 0.5)
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load(String(def["frames"])) as SpriteFrames
	spr.scale = (def.get("scale", Vector2(2.2368375, 2.2368375)) as Vector2) * EntityScale.SIZE
	spr.offset = def.get("offset", Vector2(0.0, -5.0))
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(spr)
	if shadow:
		_add_shadow(root, def, spr)
	root.add_to_group(NpcActor.GROUP)
	_family.add_child(root)
	set_feet(root, feet)
	if spr.sprite_frames.has_animation(clip):
		spr.play(clip)
	else:
		push_warning("%s: '%s' klibi yok" % [root.name, clip])
		spr.play("idle_down")
	spr.speed_scale = speed
	spr.frame = randi() % maxi(1, spr.sprite_frames.get_frame_count(spr.animation))
	return root


func _add_shadow(host: Node2D, def: Dictionary, spr: Node) -> void:
	if host.get_node_or_null("Shadow") != null:
		return
	var sh := Node2D.new()
	sh.name = "Shadow"
	host.add_child(sh)
	if spr != null:
		host.move_child(sh, spr.get_index())
	if not GroundShadow.apply_to(sh, def):
		sh.queue_free()


static func set_feet(n: Node2D, feet: Vector2) -> void:
	n.position = feet - Vector2(0.0, DepthOccludersScript.FEET_OFFSET)


static func feet_of(n: Node2D) -> Vector2:
	return n.position + Vector2(0.0, DepthOccludersScript.FEET_OFFSET)


func _sort_furniture() -> void:
	var occluders: Node = inner.get_node_or_null("DepthOccluders")
	if occluders == null:
		push_warning("ev_aile: DepthOccluders yok, esya siralamasi kurulamadi")
		return
	var groups: Dictionary = {}
	for f: Dictionary in occluders.get("fronts"):
		var layer: TileMapLayer = f["layer"]
		var on_table: bool = layer.name == &"Eşya üst"
		if not on_table and layer.name != &"ekstra":
			continue
		var bases: Dictionary = f["bases"]
		var by_base: Dictionary = {}
		for cell: Vector2i in layer.get_used_cells():
			if not SALON_KARO.has_point(cell) or not (on_table or bases.has(cell)):
				continue
			var base: float = MASA_TABAN if on_table else float(bases[cell])
			if not by_base.has(base):
				by_base[base] = {}
			by_base[base][cell] = true
		for base: float in by_base:
			var copy := layer.duplicate(0) as TileMapLayer
			for cell: Vector2i in copy.get_used_cells():
				if not (by_base[base] as Dictionary).has(cell):
					copy.erase_cell(cell)
			if not groups.has(base):
				var node := Node2D.new()
				node.name = "Esya%d" % int(base)
				node.position.y = base - 1.0 - DepthOccludersScript.FEET_OFFSET
				_family.add_child(node)
				groups[base] = node
			var host: Node2D = groups[base]
			copy.position = layer.position - host.position
			copy.z_index = 0
			host.add_child(copy)
			for cell: Vector2i in by_base[base]:
				layer.erase_cell(cell)
				for key: String in ["front", "front_unlit"]:
					if f.has(key):
						(f[key] as TileMapLayer).erase_cell(cell)


func _place_family() -> void:
	_seat(ELARA, 0)
	_seat(ALDRIC, 2)
	_actor(LYRA, "read_down", LYRA_SPOT, 0.6)
	_talon_to_fire(_actor(TALON, "idle_left", TALON_START, 0.6))
	_helper_loop(_actor(OAKLEY, "idle_right", OAKLEY_PREP, 0.6))
	_matthew = _actor(MATTHEW, "idle_left", MATTHEW_START)
	_felix = _actor(FELIX, "idle_right", FELIX_START)
	_trail = [[-REACT_DELAY, FELIX_START], [0.0, MATTHEW_START]]
	_dog = _dog_actor(Vector2(388.0, 268.0))


func _dog_actor(feet: Vector2) -> Node2D:
	var root := Node2D.new()
	root.name = "Kopek"
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load(DOG_FRAMES) as SpriteFrames
	spr.offset = Vector2(0.0, 2.0)
	spr.scale = Vector2.ONE * EntityScale.SIZE
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(spr)
	spr.position.y = (ACTOR_FEET_Y - DOG_SHADOW_Y) * EntityScale.BODY_REL
	_add_shadow(root, {"ground_shadow": DOG_SHADOW, "ground_shadow_y": ACTOR_FEET_Y}, spr)
	_family.add_child(root)
	set_feet(root, feet)
	spr.play("idle_down")
	return root


func _seat(char_id: int, index: int) -> void:
	var spot: Dictionary = house.intro_spot(index)
	if spot.is_empty():
		return
	var n: Node2D = _actor(char_id, "ride_" + String(spot["face"]), (spot["feet"] as Vector2) + SEAT_LIFT, 1.0, false)
	n.remove_from_group(NpcActor.GROUP)
	var feet: Vector2 = feet_of(n)
	set_feet(n, Vector2(feet.x, SEAT_BASE))
	(n.get_node("AnimatedSprite2D") as Node2D).position.y += (feet.y - SEAT_BASE) / n.scale.y


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func _play(n: Node2D, clip: String, face: String, speed: float = 1.0) -> void:
	var spr: AnimatedSprite2D = n.get_node("AnimatedSprite2D")
	var anim: String = clip + "_" + face
	if not spr.sprite_frames.has_animation(anim):
		anim = "idle_" + face
	if spr.animation != anim:
		spr.play(anim)
	spr.speed_scale = speed


func _walk(n: Node2D, pts: Array) -> void:
	for target: Vector2 in pts:
		while is_inside_tree():
			var here: Vector2 = feet_of(n)
			var to: Vector2 = target - here
			if to.length() < 0.5:
				break
			var face: String = ("right" if to.x > 0.0 else "left") if absf(to.x) >= absf(to.y) else ("down" if to.y > 0.0 else "up")
			_play(n, "walk", face, 0.75)
			set_feet(n, here + to.limit_length(yurume_hizi * get_process_delta_time()))
			await get_tree().process_frame


func _talon_to_fire(n: Node2D) -> void:
	await _wait(1.2)
	await _walk(n, [TALON_FIRE])
	_play(n, "idle", "up", 0.5)


func _helper_loop(n: Node2D) -> void:
	var back: Array[Vector2] = OAKLEY_PATH.duplicate()
	back.reverse()
	await _wait(randf_range(5.0, 7.0))
	while is_inside_tree():
		await _walk(n, OAKLEY_PATH + [OAKLEY_POT])
		_play(n, "idle", "right", 0.6)
		await _wait(randf_range(6.0, 8.0))
		await _walk(n, back + [OAKLEY_PREP])
		_play(n, "idle", "right", 0.6)
		await _wait(randf_range(8.0, 12.0))


func _free(p: Vector2, pad: float = BODY_PAD) -> bool:
	if not ARENA.has_point(p):
		return false
	for dx: float in [-pad, 0.0, pad]:
		if not _walk_cells.has(Vector2i(floori((p.x + dx) / 16.0), floori(p.y / 16.0))):
			return false
	for o: Rect2 in OBSTACLES:
		if o.grow(pad).has_point(p):
			return false
	return true


func _clear(a: Vector2, b: Vector2, pad: float = BODY_PAD - 1.0) -> bool:
	var n: int = maxi(1, ceili(a.distance_to(b) / 4.0))
	for i in range(1, n + 1):
		if not _free(a.lerp(b, float(i) / float(n)), pad):
			return false
	return true


func _build_grid() -> void:
	_grid = AStarGrid2D.new()
	_grid.cell_size = Vector2.ONE * GRID_STEP
	_grid.offset = ARENA.position + _grid.cell_size * 0.5
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((ARENA.size / GRID_STEP).ceil()))
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in _grid.region.size.x:
		for y in _grid.region.size.y:
			var c := Vector2i(x, y)
			_grid.set_point_solid(c, not _free(_grid.get_point_position(c), 3.0))


func _grid_cell(p: Vector2) -> Vector2i:
	var c := Vector2i(((p - ARENA.position) / GRID_STEP).floor()).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)
	if not _grid.is_point_solid(c):
		return c
	var best: Vector2i = c
	var best_d: float = INF
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			var q: Vector2i = c + Vector2i(dx, dy)
			if _grid.is_in_boundsv(q) and not _grid.is_point_solid(q):
				var d: float = _grid.get_point_position(q).distance_to(p)
				if d < best_d:
					best_d = d
					best = q
	return best


func _reach(from: Vector2, goal: Vector2) -> Vector2:
	if _clear(from, goal, 3.0):
		return goal
	var path: PackedVector2Array = _grid.get_point_path(_grid_cell(from), _grid_cell(goal))
	for i in range(path.size() - 1, 0, -1):
		if _clear(from, path[i], 3.0):
			return path[i]
	return path[mini(1, path.size() - 1)] if not path.is_empty() else goal


func _process(delta: float) -> void:
	_t += delta
	if _light != null and _light.ambient != null:
		_light.ambient.color = ortam_rengi
		for d: Dictionary in _light.source_lights() + _light.window_day_lights():
			(d["light"] as PointLight2D).energy *= isik_carpani
	if _logo != null:
		_logo.modulate.a = smoothstep(logo_gecikme, logo_gecikme + logo_belirme, _t)
	if _matthew == null:
		return
	var m0: Vector2 = feet_of(_matthew)
	var a0: Vector2 = feet_of(_felix)
	_process_matthew(delta, m0, a0)
	var m: Vector2 = feet_of(_matthew)
	_trail.append([_t, m])
	while _trail.size() > 2 and float(_trail[0][0]) < _t - TRAIL_KEEP:
		_trail.pop_front()
	_process_felix(a0)
	var a: Vector2 = feet_of(_felix)
	_process_dog(delta, m, a)
	if _log:
		_log_step(delta, m0, m, a0, a)


func _process_matthew(delta: float, m: Vector2, a: Vector2) -> void:
	if m.distance_to(_m_target) < NODE_ARRIVE:
		_next_node(m, a)
	var want: Vector2 = (_m_target - m).normalized()
	_m_dir = _m_dir.rotated(clampf(_m_dir.angle_to(want), -TURN_RATE * delta, TURN_RATE * delta))
	var step: Vector2 = _m_dir * kovalama_hizi * delta
	if not _free(m + step, 4.0):
		_m_dir = want
		step = want * kovalama_hizi * delta
	set_feet(_matthew, m + step)
	_face(_matthew, "run", step, kovalama_hizi / 64.0)


func _next_node(m: Vector2, a: Vector2) -> void:
	_node_seen[_m_node] = _t
	var best: String = ""
	var best_s: float = -INF
	for e: Array in EDGES:
		if not e.has(_m_node):
			continue
		var n: String = e[1] if e[0] == _m_node else e[0]
		if n == _m_prev or (logo_goster and LOGO_ALTI.has(n)):
			continue
		var leg: Vector2 = ((NODES[n] as Vector2) - m).normalized()
		var s: float = minf(_t - float(_node_seen.get(n, -20.0)), 20.0) * 0.12 + leg.dot(_m_dir) + randf() * 1.6
		s += clampf(((NODES[n] as Vector2).distance_to(a) - 60.0) / 40.0, -2.0, 0.5)
		if s > best_s:
			best_s = s
			best = n
	_m_prev = _m_node
	_m_node = best
	var p: Vector2 = NODES[best]
	var j: Vector2 = p + Vector2(randf_range(-NODE_JITTER, NODE_JITTER), randf_range(-NODE_JITTER, NODE_JITTER))
	_m_target = j if _free(j) and _clear(m, j) else p


func _process_felix(a: Vector2) -> void:
	var want_t: float = _t - REACT_DELAY
	var p: Vector2 = _trail[0][1]
	for i in range(1, _trail.size()):
		if float(_trail[i][0]) >= want_t:
			var t0: float = _trail[i - 1][0]
			p = (_trail[i - 1][1] as Vector2).lerp(_trail[i][1], clampf(inverse_lerp(t0, float(_trail[i][0]), want_t), 0.0, 1.0))
			break
	set_feet(_felix, p)
	if p.distance_to(a) > 0.01:
		_face(_felix, "run", p - a, kovalama_hizi / 64.0)


func _log_step(delta: float, m0: Vector2, m: Vector2, a0: Vector2, a: Vector2) -> void:
	_gap_min = minf(_gap_min, m.distance_to(a))
	_moved[0] += m.distance_to(m0)
	_moved[1] += a.distance_to(a0)
	var pts: Array[Vector2] = [m, a, feet_of(_dog)]
	for i in pts.size():
		if not _free(pts[i], 1.0):
			_bad[i] += 1
	if int(_t) != int(_t - delta):
		print("FRAGMAN t=%d en_yakin=%.1f yol_m=%.0f yol_f=%.0f m=%s f=%s kopek=%s engelde=%s" % [int(_t), _gap_min, _moved[0],
			_moved[1], m.round(), a.round(), feet_of(_dog).round(), _bad])
		_gap_min = INF
		_moved = [0.0, 0.0]


func _process_dog(delta: float, m: Vector2, a: Vector2) -> void:
	_dog_mode_t -= delta
	if _dog_mode_t <= 0.0:
		_dog_mode = randi() % 3
		_dog_side = -_dog_side
		_dog_mode_t = randf_range(2.5, 4.5)
	var focus: Vector2 = m if _dog_mode == 0 else (a if _dog_mode == 1 else (m + a) * 0.5)
	if not _free(focus, 4.0):
		focus = m
	var goal: Vector2 = focus + Vector2(18.0 * _dog_side, 10.0)
	if not _free(goal):
		goal = focus + Vector2(-18.0 * _dog_side, 10.0)
	if not _free(goal):
		goal = focus
	var d: Vector2 = feet_of(_dog)
	var way: Vector2 = _reach(d, goal)
	var to: Vector2 = way - d
	var dist: float = d.distance_to(goal)
	if _dog_running and dist < 10.0:
		_dog_running = false
	elif not _dog_running and dist > 24.0:
		_dog_running = true
	var want_v: Vector2 = to.normalized() * DOG_SPEED * clampf(dist / 30.0, 0.35, 1.0) if _dog_running else Vector2.ZERO
	_dog_vel = _dog_vel.move_toward(want_v, DOG_ACCEL * delta)
	var next: Vector2 = d + _dog_vel * delta
	if not _free(next, 2.0):
		if _free(Vector2(next.x, d.y), 2.0):
			_dog_vel.y = 0.0
		elif _free(Vector2(d.x, next.y), 2.0):
			_dog_vel.x = 0.0
		else:
			_dog_vel = Vector2.ZERO
	_dog.position += _dog_vel * delta
	_dog_clip(delta, focus - d)


func _dog_clip(delta: float, to_focus: Vector2) -> void:
	var spd: float = _dog_vel.length()
	var spr: AnimatedSprite2D = _dog.get_node("AnimatedSprite2D")
	var look: Vector2 = _dog_vel if spd > 8.0 else to_focus
	var dir: String = _dir_of(look, _dog_dir)
	if dir != _dog_dir:
		_dog_dir_t += delta
		if _dog_dir_t >= DOG_TURN_HOLD:
			_dog_dir = dir
			_dog_dir_t = 0.0
	else:
		_dog_dir_t = 0.0
	var clip: String = "idle_" + _dog_dir
	spr.speed_scale = 1.0
	if spd > 14.0:
		clip = "run_" + _dog_dir
		spr.speed_scale = clampf(spd / DOG_SPEED, 0.6, 1.2)
	elif String(spr.animation).begins_with("howl") and spr.is_playing():
		return
	elif spd < 4.0 and randf() < delta * 0.2:
		clip = "howl_" + ("left" if look.x < 0.0 else "right")
	if spr.animation != clip and spr.sprite_frames.has_animation(clip):
		var keep: bool = String(spr.animation).get_slice("_", 0) == clip.get_slice("_", 0)
		var fr: int = spr.frame
		spr.play(clip)
		if keep:
			spr.frame = fr


static func _dir_of(v: Vector2, prev: String) -> String:
	if absf(v.x) > absf(v.y) * 1.3:
		return "right" if v.x > 0.0 else "left"
	if absf(v.y) > absf(v.x) * 1.3:
		return "down" if v.y > 0.0 else "up"
	return prev


func _face(n: Node2D, clip: String, dir_v: Vector2, speed: float) -> void:
	var spr: AnimatedSprite2D = n.get_node("AnimatedSprite2D")
	var cur: String = String(spr.animation)
	var face: String = _dir_of(dir_v, cur.get_slice("_", cur.get_slice_count("_") - 1) if "_" in cur else "down")
	var want: String = clip + "_" + face
	if not spr.sprite_frames.has_animation(want):
		want = clip + ("_left" if dir_v.x < 0.0 else "_right")
		if not spr.sprite_frames.has_animation(want):
			return
	if cur != want:
		var fr: int = spr.frame
		spr.play(want)
		if cur.begins_with(clip + "_"):
			spr.frame = fr
	spr.speed_scale = speed
