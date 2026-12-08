extends RefCounted


const HUD_SCALE := 1.7
const CAMERA_CLOSER := 1.625
const FORCE_ARG := "--mobile-ui"
const MENU_MAX_SCALE := 1.6
const MENU_MIN_SCALE := 0.6
const MENU_MARGIN := 20.0
const FIT_LAYER_SCRIPTS: Array[String] = [
	"res://scripts/victory_overlay.gd",
]
const CHOICE_SIDE_W := 220.0
const CHOICE_SIDE_PAD := 16.0
const CHOICE_TOP := 124.0
const CHOICE_BOTTOM := 1050.0
const CHOICE_HEADER_FONTS := [48, 40, 32]
const CHOICE_BODY_FONTS := [48, 40, 32, 24]


static func choice_card_scale(vp: Viewport, card3x: Vector2, count: int, gap: float) -> float:
	if not enabled or vp == null:
		return 1.0
	var view: Vector2 = vp.get_visible_rect().size
	var safe: Rect2 = safe_margins(vp)
	var room_w: float = view.x - safe.position.x - safe.size.x - 2.0 * (CHOICE_SIDE_W + 2.0 * CHOICE_SIDE_PAD)
	var room_h: float = view.y - CHOICE_TOP - (view.y - CHOICE_BOTTOM) - safe.position.y - safe.size.y
	for k: float in [5.0 / 3.0, 4.0 / 3.0]:
		if card3x.x * k * count + gap * (count - 1) <= room_w and card3x.y * k <= room_h:
			return k
	return 1.0


static func choice_side_rect(vp: Viewport, left: bool, index: int, count: int, h: float) -> Rect2:
	var view: Vector2 = vp.get_visible_rect().size
	var safe: Rect2 = safe_margins(vp)
	var gap: float = 24.0
	var total: float = h * count + gap * (count - 1)
	var y: float = roundf((view.y - total) * 0.5) + index * (h + gap)
	var x: float = safe.position.x + CHOICE_SIDE_PAD if left else view.x - safe.size.x - CHOICE_SIDE_PAD - CHOICE_SIDE_W
	return Rect2(x, y, CHOICE_SIDE_W, h)


const MOBILE_LOD_RADIUS := 900.0

static var enabled: bool = false


static func detect() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") \
			or OS.get_cmdline_user_args().has(FORCE_ARG)


static func is_real_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


static func apply(tree: SceneTree) -> void:
	enabled = detect()
	if not enabled or tree == null:
		return
	var root: Window = tree.root
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if is_real_phone():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	var w: Node = load("res://scripts/mobile_menu_fit.gd").new()
	w.name = "MobileUIWatcher"
	root.add_child.call_deferred(w)
	tree.node_added.connect(w.on_node_added)


const VIBRATE_MIN_GAP_MS := 250
static var _last_vibrate_msec: int = -100000


static func vibrate_hit(frac: float) -> void:
	if not enabled or not is_real_phone() or not bool(UISound.get("touch_vibration")):
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_vibrate_msec < VIBRATE_MIN_GAP_MS:
		return
	_last_vibrate_msec = now
	Input.vibrate_handheld(int(lerpf(35.0, 90.0, clampf(frac * 4.0, 0.0, 1.0))))


static func camera_zoom(base: Vector2) -> Vector2:
	return base * CAMERA_CLOSER if enabled else base


static func lod_near_radius_sq(desktop_sq: float) -> float:
	return MOBILE_LOD_RADIUS * MOBILE_LOD_RADIUS if enabled else desktop_sq


static func safe_margins(vp: Viewport) -> Rect2:
	if not enabled or vp == null or not is_real_phone():
		return Rect2()
	var win: Vector2i = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2()
	var k: float = vp.get_visible_rect().size.x / float(win.x)
	var l: float = clampf(float(safe.position.x), 0.0, win.x * 0.15)
	var t: float = clampf(float(safe.position.y), 0.0, win.y * 0.15)
	var r: float = clampf(float(win.x - safe.end.x), 0.0, win.x * 0.15)
	var b: float = clampf(float(win.y - safe.end.y), 0.0, win.y * 0.15)
	return Rect2(l * k, t * k, r * k, b * k)


static func content_rect(root: Node, vp: Vector2) -> Rect2:
	var acc := Rect2()
	var has := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			var ctl := c as Control
			if ctl == null or not ctl.visible:
				continue
			var r: Rect2 = ctl.get_global_rect().abs()
			var big: bool = r.size.x >= vp.x * 0.85 and r.size.y >= vp.y * 0.85
			var tiny: bool = r.size.x < 4.0 or r.size.y < 4.0
			if big or tiny:
				stack.append(ctl)
			elif has:
				acc = acc.merge(r)
			else:
				acc = r
				has = true
	return acc if has else Rect2()


static func fit_scale(content: Vector2, vp: Vector2) -> float:
	if content.x < 1.0 or content.y < 1.0:
		return 1.0
	var s: float = minf((vp.x - 2.0 * MENU_MARGIN) / content.x, (vp.y - 2.0 * MENU_MARGIN) / content.y)
	return clampf(s, MENU_MIN_SCALE, MENU_MAX_SCALE)


static func fit_transform(content: Rect2, s: float, vp: Vector2) -> Transform2D:
	var size: Vector2 = content.size * s
	var pos: Vector2 = content.get_center() - size * 0.5
	pos.x = clampf(pos.x, MENU_MARGIN, maxf(MENU_MARGIN, vp.x - MENU_MARGIN - size.x))
	pos.y = clampf(pos.y, MENU_MARGIN, maxf(MENU_MARGIN, vp.y - MENU_MARGIN - size.y))
	return Transform2D(0.0, Vector2(s, s), 0.0, pos - content.position * s)
