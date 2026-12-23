extends SceneTree
## Pişmiş yaratık parçalanmasının görsel kanıtı (kare şeridi). Karolu atlası çalışma zamanıyla AYNI ayrıştırıcıdan (CreatureGibFx.load_now) okur.
##   Godot --headless --path . -s res://tools/preview_creature_gibs.gd -- onizleme out=docs/yaratik_parcalanma/onizleme_faz2.png [kimlik|@profil ...]
##   Godot --headless --path . -s res://tools/preview_creature_gibs.gd -- akicilik id=goblin1 out=docs/yaratik_parcalanma/akicilik.png
## onizleme: her yaratıktan "yan" yönü, çeşit 0'ın ilk / orta / son karesi. akicilik: aynı kayıt 60 fps ekranda ESKİ (12 örnek, tutmalı) ve YENİ (30 fps) olarak.

const Fx := preload("res://scripts/creature_gib_fx.gd")
const Profiles := preload("res://scripts/creature_gib_profiles.gd")
const OLD_TIMES: Array[float] = [0.0, 0.06, 0.12, 0.2, 0.28, 0.38, 0.5, 0.65, 0.85, 1.1, 1.5, 2.6]
const BG := Color(0.27, 0.35, 0.2)
const G := {
	"a": "010101111101101", "b": "110101110101110", "c": "011100100100011", "d": "110101101101110", "e": "111100110100111",
	"f": "111100110100100", "g": "011100101101011", "h": "101101111101101", "i": "111010010010111", "j": "001001001101010",
	"k": "101101110101101", "l": "100100100100111", "m": "101111111101101", "n": "110101101101101", "o": "010101101101010",
	"p": "110101110100100", "q": "010101101111011", "r": "110101110101101", "s": "011100010001110", "t": "111010010010010",
	"u": "101101101101111", "v": "101101101101010", "w": "101101111111101", "x": "101101010101101", "y": "101101010010010",
	"z": "111001010100111", "0": "111101101101111", "1": "010110010010111", "2": "110001010100111", "3": "110001010001110",
	"4": "101101111001001", "5": "111100110001110", "6": "011100111101111", "7": "111001010010010", "8": "111101111101111",
	"9": "111101111001110", "_": "000000000000111", "#": "101111101111101", " ": "000000000000000", ":": "000010000010000",
}


func _init() -> void:
	var args: Array[String] = []
	for a in OS.get_cmdline_user_args():
		args.append(a)
	var out := "docs/yaratik_parcalanma/onizleme_faz2.png"
	var ids: Array[String] = []
	var mode := "onizleme"
	var one := "goblin1"
	for a in args:
		if a == "onizleme" or a == "akicilik":
			mode = a
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("id="):
			one = a.substr(3)
		elif a.begins_with("@"):
			ids.append_array(Profiles.ids_of(a.substr(1)))
		else:
			ids.append(a)
	if mode == "akicilik":
		_akicilik(one, out)
	else:
		if ids.is_empty():
			for id in Profiles.all_ids():
				if Profiles.profile_of(id) != "insan" or id.begins_with("zombie"):
					ids.append(id)
		_onizleme(ids, out)
	quit()


func _text(img: Image, x: int, y: int, s: String, c := Color(1, 1, 1)) -> void:
	for ch in s.to_lower():
		var gl: String = G.get(ch, G[" "])
		for i in 15:
			if gl[i] == "1":
				img.set_pixel(x + i % 3, y + i / 3, c)
		x += 4


## Şerit si'nin fi. karesini tuval boyutunda Image olarak yeniden kurar (çalışma zamanının _draw'ı ile aynı karo okuma).
func _frame_img(d: Dictionary, si: int, fi: int, size: Vector2i) -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var atlas: Image = (d["tex"] as Texture2D).get_image()
	var t: int = int(d["tile"])
	var cols: int = int(d["cols"])
	var og: Vector2i = d["org"]
	var seq: PackedInt32Array = (d["seqs"] as Array)[si]
	var o: int = (d["idx"] as Array)[si][fi]
	for k in seq[o]:
		var e: int = seq[o + 1 + k]
		var no: int = e & 0xffff
		var dst := Vector2i(((e >> 16) & 255) * t, (e >> 24) * t)
		img.blit_rect(atlas, Rect2i((no % cols) * t, (no / cols) * t, t, t), dst)
	return img


func _at_step(d: Dictionary, si: int, step: int) -> int:
	var st: PackedInt32Array = (d["starts"] as Array)[si]
	var best := 0
	for i in st.size():
		if st[i] <= step:
			best = i
	return best


func _canvas(d: Dictionary) -> Vector2i:
	var og: Vector2i = d["org"]
	return Vector2i(og.x * 2, og.y + 70)


func _onizleme(ids: Array[String], out: String) -> void:
	var cells: Array = []
	for id in ids:
		if not Fx.load_now(id):
			print("ATLANDI ", id)
			continue
		var d: Dictionary = Fx._res[id]
		var cv: Vector2i = _canvas(d)
		var si := 4
		var n: int = (d["starts"] as Array)[si].size()
		var picks: Array[int] = [0, n / 2, n - 1]
		var imgs: Array = []
		var bb := Rect2i()
		var first := true
		for fi in picks:
			var im: Image = _frame_img(d, si, fi, cv)
			imgs.append(im)
		for fi in n:
			var u: Rect2i = _frame_img(d, si, fi, cv).get_used_rect()
			if u.size.x > 0:
				bb = u if first else bb.merge(u)
				first = false
		cells.append({"id": id, "imgs": imgs, "bb": bb.grow(2), "org": d["org"]})
	var colw := 3
	var x := 0
	var y := 0
	var rowh := 0
	var maxw := 1500
	var place: Array = []
	for c: Dictionary in cells:
		var bb: Rect2i = c["bb"]
		var w: int = bb.size.x * 3 + 8
		if x + w > maxw:
			x = 0
			y += rowh + 4
			rowh = 0
		place.append(Vector2i(x, y))
		x += w + 6
		rowh = maxi(rowh, bb.size.y + 10)
	var out_img := Image.create(maxw, y + rowh + 4, false, Image.FORMAT_RGBA8)
	out_img.fill(BG)
	for i in cells.size():
		var c: Dictionary = cells[i]
		var bb: Rect2i = c["bb"]
		var p: Vector2i = place[i]
		_text(out_img, p.x + 1, p.y + 1, c["id"])
		for j in 3:
			var dst := Rect2i(p.x + j * (bb.size.x + 4), p.y + 9, bb.size.x, bb.size.y)
			_blend(out_img, c["imgs"][j], bb, dst.position)
	out_img.save_png(ProjectSettings.globalize_path("res://" + out) if not out.is_absolute_path() else out)
	print("onizleme: ", cells.size(), " yaratik -> ", out, " (", out_img.get_width(), "x", out_img.get_height(), ")")


func _blend(dst: Image, src: Image, rect: Rect2i, at: Vector2i) -> void:
	for yy in rect.size.y:
		for xx in rect.size.x:
			var sx := rect.position.x + xx
			var sy := rect.position.y + yy
			if sx < 0 or sy < 0 or sx >= src.get_width() or sy >= src.get_height():
				continue
			var c: Color = src.get_pixel(sx, sy)
			if c.a <= 0.0:
				continue
			var px := at.x + xx
			var py := at.y + yy
			if px >= dst.get_width() or py >= dst.get_height():
				continue
			dst.set_pixel(px, py, dst.get_pixel(px, py).blend(c))


func _akicilik(id: String, out: String) -> void:
	if not Fx.load_now(id):
		print("yok: ", id)
		return
	var d: Dictionary = Fx._res[id]
	var cv: Vector2i = _canvas(d)
	var og: Vector2i = d["org"]
	var si := 4
	var ticks := 30
	var cols := 15
	var region := Rect2i(og.x - 56, og.y - 66, 112, 84)
	var panel_h: int = (ticks / cols) * (region.size.y + 2)
	var out_img := Image.create(cols * (region.size.x + 2), panel_h * 2 + 28, false, Image.FORMAT_RGBA8)
	out_img.fill(BG)
	for pnl in 2:
		var y0: int = 10 + pnl * (panel_h + 10)
		_text(out_img, 2, y0 - 8, ("ESKI 12 ornek (tutmali): t=0..0.5s, her hucre 1/60 sn" if pnl == 0 else "YENI 30 fps: t=0..0.5s, her hucre 1/60 sn"))
		var prev := -1
		var changes := 0
		for k in ticks:
			var t: float = float(k) / 60.0
			var step: int
			if pnl == 0:
				var tt := 0.0
				for ot in OLD_TIMES:
					if ot <= t + 0.0001:
						tt = ot
				step = int(round(tt * 30.0))
			else:
				step = int(round(t * 30.0))
			var fi: int = _at_step(d, si, step)
			if fi != prev:
				changes += 1
			prev = fi
			var im: Image = _frame_img(d, si, fi, cv)
			var dst := Vector2i((k % cols) * (region.size.x + 2), y0 + (k / cols) * (region.size.y + 2))
			for yy in region.size.y:
				for xx in region.size.x:
					out_img.set_pixel(dst.x + xx, dst.y + yy, BG.darkened(0.15))
			_blend(out_img, im, region, dst)
			_text(out_img, dst.x + 1, dst.y + 1, str(fi))
		print(("eski" if pnl == 0 else "yeni"), " 0.5 sn icinde farkli kare degisimi: ", changes, " (", float(changes) / 0.5, " kare/sn)")
	out_img.save_png(ProjectSettings.globalize_path("res://" + out) if not out.is_absolute_path() else out)
	print("akicilik -> ", out)
