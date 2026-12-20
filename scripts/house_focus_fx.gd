extends Node2D
class_name HouseFocusFx


const HandTable := preload("res://scripts/house_focus_hands.gd")
const ANIM_PREFIX := "odak_"
const PLAYER_GROUPS: Array[StringName] = [&"player", &"remote_players"]
const HAND_BAND := Vector2i(14, 30)
const FEET_OFFSET := 15.0 * 0.85
const MIN_RISE := 26.0
const INDOOR_RISE := 44.0
const GROW_SECONDS := 0.3
const FEED_GAP := 0.32
const ABSORB_SECONDS := 0.5
const FEED_SOUND: AudioStreamWAV = preload("res://assets/audio/ev/kalkan_aktarim_loop.wav")
const SOUND_DB := 8.0
const SOUND_SILENT_DB := -30.0
const SOUND_FADE_IN := 0.08
const SOUND_FADE_OUT := 0.18
const SOUND_MAX_DISTANCE := 520.0
const C_CORE := Color(0.93, 0.99, 1.0)
const C_MID := Color(0.64, 0.87, 1.0)
const C_EDGE := Color(0.38, 0.64, 0.96)

static var _hand_cache: Dictionary = {}
static var _image_cache: Dictionary = {}

var siege: HouseSiege = null
var ward: HouseWard = null
var _t: float = 0.0
var _streams: Dictionary = {}
var _was_drawn: bool = false


func setup(s: HouseSiege, w: HouseWard) -> void:
	siege = s
	ward = w
	top_level = true
	global_position = Vector2.ZERO
	z_index = 40


static func is_focus_anim(anim_name: String) -> bool:
	return anim_name.begins_with(ANIM_PREFIX)


func stream_count() -> int:
	return _streams.size()


func _focusing_players() -> Array[Node2D]:
	var out: Array[Node2D] = []
	if not is_inside_tree():
		return out
	for g: StringName in PLAYER_GROUPS:
		for n: Node in get_tree().get_nodes_in_group(g):
			var p: Node2D = n as Node2D
			if p == null or not p.is_visible_in_tree():
				continue
			var a: AnimatedSprite2D = p.get("anim") as AnimatedSprite2D
			if a != null and a.is_visible_in_tree() and is_focus_anim(String(a.animation)):
				out.append(p)
	return out


func _process(delta: float) -> void:
	_t += delta
	var seen: Dictionary = {}
	for p: Node2D in _focusing_players():
		var id: int = p.get_instance_id()
		seen[id] = true
		var s: Dictionary = _streams.get(id, {"age": 0.0, "absorbs": [], "feed": 0.0})
		s["age"] = float(s["age"]) + delta
		var hands: Array[Vector2] = hand_points(p.get("anim") as AnimatedSprite2D)
		s["hands"] = hands
		s["feet"] = p.global_position + Vector2(0.0, FEET_OFFSET)
		if not s.has("sound"):
			s["sound"] = _start_sound(p.global_position)
		(s["sound"] as AudioStreamPlayer2D).global_position = p.global_position
		var indoor: bool = HouseInterior.in_interior(p.global_position)
		s["indoor"] = indoor
		s["land"] = landing_point(siege, s["feet"], (hands[0] + hands[1]) * 0.5, indoor)
		s["feed"] = float(s["feed"]) - delta
		if float(s["feed"]) <= 0.0 and float(s["age"]) > GROW_SECONDS:
			s["feed"] = FEED_GAP
			_absorb(s)
		var absorbs: Array = s["absorbs"]
		for i in absorbs.size():
			absorbs[i] = float(absorbs[i]) + delta / ABSORB_SECONDS
		s["absorbs"] = absorbs.filter(func(v: float) -> bool: return v < 1.0)
		_streams[id] = s
	for id: int in _streams.keys():
		if not seen.has(id):
			_stop_sound(_streams[id]["sound"])
			_streams.erase(id)
	if not _streams.is_empty() or _was_drawn:
		queue_redraw()
	_was_drawn = not _streams.is_empty()


func _start_sound(at: Vector2) -> AudioStreamPlayer2D:
	var wav: AudioStreamWAV = FEED_SOUND
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
	var snd := AudioStreamPlayer2D.new()
	snd.stream = wav
	snd.max_distance = SOUND_MAX_DISTANCE
	snd.volume_db = SOUND_SILENT_DB
	snd.position = at
	add_child(snd)
	snd.play()
	snd.create_tween().tween_property(snd, "volume_db", SOUND_DB, SOUND_FADE_IN)
	return snd


func _stop_sound(snd: AudioStreamPlayer2D) -> void:
	var tw: Tween = snd.create_tween()
	tw.tween_property(snd, "volume_db", SOUND_SILENT_DB, SOUND_FADE_OUT)
	tw.tween_callback(snd.queue_free)


static func landing_point(s: HouseSiege, feet: Vector2, hands_mid: Vector2, indoor: bool) -> Vector2:
	if indoor or s == null:
		return hands_mid - Vector2(0.0, INDOOR_RISE)
	var c: Vector2 = s.ward_center()
	var r: float = s.ward_radius()
	var k: float = HouseSiege.WARD_K
	var q: Vector2 = feet - c
	var ground: float = Vector2(q.x, q.y / k).length()
	var h: float = sqrt(maxf(r * r - ground * ground, 0.0))
	var y: float = feet.y - h * sqrt(1.0 - k * k)
	return Vector2(hands_mid.x, minf(y, hands_mid.y - MIN_RISE)).round()


static func hand_points(a: AnimatedSprite2D) -> Array[Vector2]:
	var px: Array[Vector2] = _hand_pixels(a)
	var out: Array[Vector2] = []
	var tex: Texture2D = null
	if a != null and a.sprite_frames != null and a.sprite_frames.has_animation(a.animation):
		tex = a.sprite_frames.get_frame_texture(a.animation, a.frame)
	var fs: Vector2 = tex.get_size() if tex != null else Vector2(48.0, 48.0)
	for v: Vector2 in px:
		var local: Vector2 = v + Vector2(0.5, 0.5) - (fs * 0.5 if a == null or a.centered else Vector2.ZERO)
		if a != null and a.flip_h:
			local.x = -local.x
		out.append(a.to_global(local + a.offset) if a != null else local)
	return out


static func _hand_pixels(a: AnimatedSprite2D) -> Array[Vector2]:
	var fallback: Array[Vector2] = [Vector2(12.0, 21.0), Vector2(35.0, 21.0)]
	if a == null or a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation):
		return fallback
	var tex: AtlasTexture = a.sprite_frames.get_frame_texture(a.animation, a.frame) as AtlasTexture
	if tex == null or tex.atlas == null:
		return fallback
	var known: Variant = (HandTable.POINTS.get(tex.atlas.resource_path, {}) as Dictionary).get(Vector2i(tex.region.position), null)
	if known != null:
		return [Vector2(known[0]), Vector2(known[1])]
	var key: String = "%s|%s" % [tex.atlas.resource_path, tex.region]
	if _hand_cache.has(key):
		return _hand_cache[key]
	var img: Image = _image_cache.get(tex.atlas.resource_path)
	if img == null:
		img = tex.atlas.get_image()
		if img == null:
			return fallback
		if img.is_compressed():
			img.decompress()
		_image_cache[tex.atlas.resource_path] = img
	var reg: Rect2i = Rect2i(tex.region)
	var lo := Vector2(INF, 0.0)
	var hi := Vector2(-INF, 0.0)
	var lo_n: int = 0
	var hi_n: int = 0
	for y in range(HAND_BAND.x, mini(HAND_BAND.y, reg.size.y)):
		for x in reg.size.x:
			if img.get_pixel(reg.position.x + x, reg.position.y + y).a < 0.5:
				continue
			if x < lo.x:
				lo = Vector2(x, y)
				lo_n = 1
			elif x == int(lo.x):
				lo.y += y
				lo_n += 1
			if x > hi.x:
				hi = Vector2(x, y)
				hi_n = 1
			elif x == int(hi.x):
				hi.y += y
				hi_n += 1
	if lo_n == 0 or hi_n == 0:
		return fallback
	var res: Array[Vector2] = [Vector2(lo.x, roundf(lo.y / lo_n)), Vector2(hi.x, roundf(hi.y / hi_n))]
	_hand_cache[key] = res
	return res


static func _band(a: float, steps: float = 4.0) -> float:
	return floorf(clampf(a, 0.0, 1.0) * steps + 0.5) / steps


func _px(p: Vector2, c: Color, a: float, size: float = 1.0) -> void:
	if a <= 0.0:
		return
	var o: Vector2 = (p - Vector2(size, size) * 0.5).round()
	draw_rect(Rect2(o, Vector2(size, size)), Color(c, a))


static func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, u: float) -> Vector2:
	var v: float = 1.0 - u
	return a * v * v * v + b * 3.0 * v * v * u + c * 3.0 * v * u * u + d * u * u * u


static func ribbon_point(hand: Vector2, land: Vector2, side: float, u: float, t: float, wave: float) -> Vector2:
	var rise: float = hand.y - land.y
	var p: Vector2 = _bez(hand, hand + Vector2(side * 9.0, -rise * 0.28), land + Vector2(side * 5.0, rise * 0.3), land, u)
	return p + Vector2(sin(u * 10.0 - t * 6.0 + side * 1.6) * wave * 4.0 * u * (1.0 - u), 0.0)


func _absorb(s: Dictionary) -> void:
	(s["absorbs"] as Array).append(0.0)
	if ward != null and not bool(s.get("indoor", false)):
		ward.feed()


func _draw() -> void:
	for s: Dictionary in _streams.values():
		var hands: Array[Vector2] = s["hands"]
		var land: Vector2 = s["land"]
		var grow: float = clampf(float(s["age"]) / GROW_SECONDS, 0.0, 1.0)
		var fade: float = 0.55 if bool(s["indoor"]) else 1.0
		_draw_ribbons(hands, land, grow, fade)
		_draw_hands(hands, fade)
		for v: float in s["absorbs"]:
			_draw_absorb(land, v, fade)
		if grow >= 1.0:
			_draw_flare(land, fade)


func _draw_hands(hands: Array[Vector2], fade: float) -> void:
	var pulse: float = 0.75 + 0.25 * sin(_t * 5.0)
	for h: Vector2 in hands:
		_px(h, C_MID, _band(0.5 * pulse) * fade, 3.0)
		_px(h, C_CORE, _band(0.95 * pulse) * fade)
		for d: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			_px(h + d, C_EDGE, _band(0.35 * pulse) * fade)


func _draw_absorb(land: Vector2, u: float, fade: float) -> void:
	var rx: float = lerpf(15.0, 2.0, u * u)
	var ry: float = rx * 0.5
	var a: float = _band(0.3 + 0.6 * u) * fade
	var n: int = int(ceilf(TAU * rx)) + 4
	var last := Vector2(INF, INF)
	for i in n:
		var ang: float = TAU * float(i) / n
		var p: Vector2 = (land + Vector2(cos(ang) * rx, sin(ang) * ry)).round()
		if p != last:
			last = p
			_px(p, C_MID.lerp(C_CORE, u), a)


func _draw_flare(land: Vector2, fade: float) -> void:
	var pulse: float = 0.6 + 0.4 * sin(_t * 7.0)
	var arm: int = 2 + int(round(pulse * 2.0))
	_px(land, C_CORE, fade, 2.0)
	for i in range(1, arm + 1):
		var a: float = _band(0.8 * (1.0 - float(i) / (arm + 1))) * fade
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_px(land + d * (i + 0.5), C_MID, a)


func _draw_ribbons(hands: Array[Vector2], land: Vector2, grow: float, fade: float) -> void:
	for i in hands.size():
		var side: float = -1.0 if i == 0 else 1.0
		var hand: Vector2 = hands[i]
		var steps: int = int(ceilf((hand.y - land.y) * 1.6)) + 8
		var last := Vector2(INF, INF)
		for j in steps + 1:
			var u: float = float(j) / steps
			if u > grow:
				break
			var p: Vector2 = ribbon_point(hand, land, side, u, _t, 1.0).round()
			if p == last:
				continue
			last = p
			var bead: float = 0.0
			for b in 3:
				var ph: float = fposmod(_t * 0.8 + float(b) / 3.0 + side * 0.12, 1.0)
				bead = maxf(bead, 1.0 - absf(u - ph) * 14.0)
			var base: float = 0.38 + 0.22 * u
			_px(p + Vector2(1, 0), C_EDGE, _band(base * 0.45) * fade)
			_px(p - Vector2(1, 0), C_EDGE, _band(base * 0.45) * fade)
			_px(p, C_MID.lerp(C_CORE, clampf(bead, 0.0, 1.0)), _band(base + 0.55 * clampf(bead, 0.0, 1.0)) * fade)
