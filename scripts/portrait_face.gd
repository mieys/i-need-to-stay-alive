extends RefCounted


const LobbyUI := preload("res://scripts/menu_lobby_ui.gd")
const RandomCharacter := preload("res://scripts/random_character.gd")
const HudThemeColors := preload("res://scripts/hud_theme.gd")
const BG_DIR := "res://assets/ui/portrait_bg/"
const PANEL_N := 18
const PARTY_N := 16
const BG_SIZE := 28
const FACE_OY := {1: [0, 2], 2: [4, 6], 3: [2, 4], 4: [6, 8], 5: [5, 7], 7: [2, 4], 8: [2, 4], 9: [2, 4], 10: [4, 6], 11: [3, 5], 12: [4, 6],
	13: [2, 4], 14: [2, 4], 15: [4, 6], 16: [0, 2], 17: [0, 2], 18: [0, 2], 19: [0, 2], 20: [0, 2]}
const DEFAULT_OY := [2, 4]

static var _cache: Dictionary = {}


static func face(char_id: int, n: int) -> Texture2D:
	var key: String = "f%d_%d" % [char_id, n]
	if _cache.has(key):
		return _cache[key]
	var path: String = str(Characters.get_def(char_id).get("portrait", ""))
	var base: Texture2D = LobbyUI.face_texture(path)
	var out: Texture2D = base
	if base is AtlasTexture:
		var r: Rect2 = (base as AtlasTexture).region
		var oys: Array = FACE_OY.get(char_id, DEFAULT_OY)
		var oy: int = int(oys[0] if n == PANEL_N else oys[1])
		oy = clampi(oy, 0, int(r.size.y) - n)
		var ox: int = int((r.size.x - n) / 2)
		var at := AtlasTexture.new()
		at.atlas = (base as AtlasTexture).atlas
		at.region = Rect2(r.position + Vector2(ox, oy), Vector2(n, n))
		out = at
	_cache[key] = out
	return out


static func background(char_id: int, n: int) -> Texture2D:
	var key: String = "b%d_%d" % [char_id, n]
	if _cache.has(key):
		return _cache[key]
	var path: String = BG_DIR + "%d.png" % char_id
	var out: Texture2D = null
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		if tex:
			var ox: int = (BG_SIZE - n) / 2
			var oy: int = maxi(0, (BG_SIZE - n) / 2 - 1)
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(ox, oy, n, n)
			out = at
	_cache[key] = out
	return out


static func face_icon(char_id: int, bw: float, dim: bool = false) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.custom_minimum_size = Vector2(bw, bw)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if RandomCharacter.is_random(char_id):
		cc.add_child(_random_box(bw, dim))
		return cc
	var ftex: Texture2D = LobbyUI.face_texture(str(Characters.get_def(char_id).get("portrait", "")))
	if ftex == null:
		return cc
	var ts: Vector2 = ftex.get_size()
	var k: float = floorf(bw / maxf(ts.x, ts.y))
	if k < 1.0:
		k = bw / maxf(ts.x, ts.y)
	var box := Control.new()
	box.custom_minimum_size = (ts * k).floor()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.clip_contents = true
	var bg: Texture2D = background(char_id, int(ts.x))
	for tex: Texture2D in ([bg, ftex] if bg else [ftex]):
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(tr)
	if dim:
		box.modulate = Color(0.45, 0.45, 0.5, 1.0)
	cc.add_child(box)
	return cc


static func _random_box(bw: float, dim: bool) -> Control:
	var k: float = maxf(1.0, floorf(bw / LobbyUI.FACE_ART))
	var box := ColorRect.new()
	box.color = HudThemeColors.PANEL
	box.custom_minimum_size = Vector2(k, k) * LobbyUI.FACE_ART
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.name = "RandomIcon"
	icon.texture = RandomCharacter.ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = RandomCharacter.ICON.get_size() * k
	icon.position = ((box.custom_minimum_size - icon.size) * 0.5).floor()
	box.add_child(icon)
	if dim:
		box.modulate = Color(0.45, 0.45, 0.5, 1.0)
	return box


static func framed_icon(char_id: int, face_bw: float, frame_px: float = 2.0, dim: bool = false) -> CenterContainer:
	var inner: CenterContainer = face_icon(char_id, face_bw)
	var face_size := Vector2(face_bw, face_bw).floor()
	var box: Control = null
	if inner.get_child_count() > 0:
		box = inner.get_child(0) as Control
		face_size = box.custom_minimum_size
		inner.remove_child(box)
	inner.free()
	return wrap_framed(box, face_size, frame_px, dim)


static func wrap_framed(box: Control, face_size: Vector2, frame_px: float = 2.0, dim: bool = false) -> CenterContainer:
	var t: float = maxf(1.0, roundf(frame_px))
	var border: float = 4.0 * t
	var holder := FramedPortrait.new()
	holder.custom_minimum_size = face_size + Vector2(border, border) * 2.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if box:
		box.position = Vector2(border, border)
		box.size = face_size
		holder.add_child(box)
	holder.frame = FrameLayer.new()
	holder.frame.t = t
	holder.frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(holder.frame)
	if dim:
		holder.modulate = Color(0.45, 0.45, 0.5, 1.0)
	var cc := CenterContainer.new()
	cc.custom_minimum_size = holder.custom_minimum_size
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(holder)
	return cc


class FramedPortrait extends Control:
	const HudTheme := preload("res://scripts/hud_theme.gd")
	var frame: FrameLayer = null

	func set_accent(c: Color) -> void:
		if frame and frame.accent != c:
			frame.accent = c
			frame.queue_redraw()

	func set_palette(p: Array) -> void:
		if frame and frame.pal != p:
			frame.pal = p
			frame.queue_redraw()

	func _draw() -> void:
		var b: float = 3.0 * (frame.t if frame else 2.0)
		draw_rect(Rect2(Vector2(b, b), size - Vector2(b, b) * 2.0), HudTheme.OUTLINE)


class FrameLayer extends Control:
	const HudTrayFrame := preload("res://scripts/hud_tray_frame.gd")
	var t: float = 2.0
	var accent: Color = Color(0, 0, 0, 0)
	var pal: Array = []

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		HudTrayFrame.draw_local(self, Rect2(Vector2.ZERO, size), t, accent, pal)
