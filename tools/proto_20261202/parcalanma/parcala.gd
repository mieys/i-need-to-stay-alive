extends Node2D

## PARÇALANMA prototipi (2026-12-02): ölüm anındaki karakter karesini kafa / gövde / 2 kol / 2 bacak (+ kanat / pelerin
## uçları) parçalarına keser - her karakterin KENDİ pikselleri, karaktere özgü çizim YOK. Kesik kenarları 1 px kan kırmızısı.
## Üstüne ORTAK organ / kemik / et seti (kodla, tek palet, 1 px bordo kontur) + kan damlaları / lekeler.
## Üstten görünüşte sahte yükseklik (z): parça havaya fırlar, çeyrek tur döner (piksel bozulmasın diye 90° adım),
## yere çarpıp seker, kayıp durur; sonra bantlı (4 basamak) solar. Dither / tek piksel toz YOK.
## Birim = karakter sanat pikseli; (0,0) = ayak ortası. Aynı tohum (seed) her istemcide aynı saçılmayı verir (MP: tek olay).
## 3. tur (kullanıcı): aksesuar ayrı parça (şapka = karakter başına "hat_rows", halka gibi KOPUK parçalar otomatik); kopan kafa ölü
## dursun (kesme "acı" karesinden - gözler kapalı -, solgun ten, yüzde pıhtı); parçalar öldürücü darbenin TERSİNE rastgele saçılır.

enum Mode { HIT, BOOM }
enum { P_HEAD, P_TORSO, P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R, P_SIDE_L, P_SIDE_R, P_HAT, N_PARTS } ## N_PARTS ve sonrası = kopuk aksesuarlar

## 48x48 setlerin ortak gövde şablonu (ayak tabanından yukarı, sanat px) - ölçüm: tools/proto_20261202/parcalanma/out/_olcu.png
const NECK_UP := 20.0
const HIP_UP := 8.0
const ARM_IN := 4.5
const ARM_OUT := 8.5
const TORSO_Z := 14.0
const GRAV := 360.0
const DT := 1.0 / 120.0

const CUT := Color8(178, 30, 38)
const BLOOD := Color8(150, 18, 28)
const BLOOD_D := Color8(108, 12, 24)
const BLOOD_L := Color8(200, 46, 48)
const OUTLINE := Color8(70, 14, 26)
## Oyundaki düşük can lekesiyle aynı renkler (shaders/low_hp_wounds.gdshader)
const CLOT := Color(0.33, 0.04, 0.07)
const FRESH := Color(0.52, 0.06, 0.10)

## Doğal fırlama yönleri (üstten görünüş: -y = geriye/yukarı, +y = kameraya doğru)
const NATURAL: Array[Vector2] = [
	Vector2(0.0, -1.0), Vector2(0.0, 0.2), Vector2(-1.0, -0.15), Vector2(1.0, -0.15),
	Vector2(-0.6, 1.0), Vector2(0.6, 1.0), Vector2(-1.0, -0.5), Vector2(1.0, -0.5), Vector2(0.0, -1.0),
]

## Ortak organ seti: dolgu maskesi (a açık / b orta / c koyu) + 3 ton; kontur otomatik eklenir.
const ORGANS := {
	"bagirsak": [[".aa..aa", "abbaabb", "bb..bb."], [Color8(238, 152, 160), Color8(204, 100, 118), Color8(150, 58, 78)]],
	"et": [[".ab.", "abbc", "bbcc", ".cc."], [Color8(214, 70, 70), Color8(170, 36, 46), Color8(118, 20, 34)]],
	"kemik": [["aa....aa", ".aaaaab.", "aa....bb"], [Color8(240, 232, 212), Color8(196, 184, 160), Color8(150, 136, 118)]],
	"ciger": [["abb.", "bbcc", ".cc."], [Color8(150, 60, 70), Color8(120, 40, 56), Color8(86, 26, 44)]],
	"parca": [["ab", "bc"], [Color8(214, 70, 70), Color8(170, 36, 46), Color8(118, 20, 34)]],
}
const ORGAN_LIST_HIT: Array[String] = ["bagirsak", "et", "kemik", "parca"]
const ORGAN_LIST_BOOM: Array[String] = ["bagirsak", "et", "kemik", "ciger", "bagirsak", "parca", "parca"]
const BONE_OUTLINE := Color8(74, 50, 40)

var fade_at := 8.0
var fade_len := 0.8

var _rng := RandomNumberGenerator.new()
var _bodies: Array = []
var _drops: Array = []
var _decals: Array = []
var _t := -1.0
var _acc := 0.0
var _mode := 0
var _hit_dir := Vector2.RIGHT
var _tops := PackedInt32Array()
var _n_labels := N_PARTS


## img: ölüm anındaki kare (48x48). ref: karede ayak noktası (sprite ile hizalı; x = kare ortası, y = opak alt kenar).
## opts: {"hat_rows": karenin opak tepesinden kaç satır şapka} (karakter başına; yoksa 0).
func start(img: Image, ref: Vector2, seed_v: int, mode: int, hit_dir := Vector2.RIGHT, opts := {}) -> void:
	_rng.seed = seed_v
	_mode = mode
	_hit_dir = hit_dir.normalized()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var cx: float = _feet_center(img, int(ref.y))
	var lab: PackedInt32Array = _label(img, cx, ref.y, int(opts.get("hat_rows", 0)))
	_build_parts(img, lab, ref)
	_spawn_organs()
	_spawn_drops()
	## Durduğu yerde büyüyen ana kan gölü
	_decals.append({"p": Vector2(0, 0), "r": 0.0, "max": 6.0 if mode == Mode.HIT else 7.0, "grow": 4.0, "discs": []})
	_t = 0.0
	queue_redraw()


func is_done() -> bool:
	return _t >= fade_at + fade_len


func advance(dt: float) -> void:
	if _t < 0.0:
		return
	_acc += dt
	while _acc >= DT:
		_acc -= DT
		_step(DT)
	queue_redraw()


# ---------------------------------------------------------------- kesme

func _feet_center(img: Image, fy: int) -> float:
	var s := 0.0
	var n := 0
	for y in range(maxi(fy - 4, 0), fy):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.1:
				s += float(x) + 0.5
				n += 1
	return s / float(n) if n > 0 else img.get_width() * 0.5


## -1/0/+1 arası yumuşak rastgele yürüyüş: kesikler cetvel gibi düz değil, yırtık dursun.
func _jag(n: int) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(n)
	var v := 0
	for i in n:
		if _rng.randf() < 0.35:
			v = clampi(v + (1 if _rng.randf() < 0.5 else -1), -1, 1)
		a[i] = float(v)
	return a


func _label(img: Image, cx: float, fy: float, hat_rows: int) -> PackedInt32Array:
	var w := img.get_width()
	var h := img.get_height()
	var lab := PackedInt32Array()
	lab.resize(w * h)
	lab.fill(-1)
	var jn := _jag(w)
	var jh := _jag(w)
	var jm := _jag(h)
	var js := _jag(h)
	var count := PackedInt32Array()
	count.resize(N_PARTS)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a < 0.1:
				continue
			var dx: float = float(x) + 0.5 - cx
			var id := P_TORSO
			if float(y) < fy - NECK_UP + jn[x]:
				id = P_HEAD
			elif float(y) >= fy - HIP_UP + jh[x]:
				id = P_LEG_L if dx + jm[y] * 0.5 < 0.0 else P_LEG_R
			elif absf(dx) > ARM_OUT + js[y]:
				id = P_SIDE_L if dx < 0.0 else P_SIDE_R
			elif absf(dx) > ARM_IN + js[y]:
				id = P_ARM_L if dx < 0.0 else P_ARM_R
			lab[y * w + x] = id
			count[id] += 1
	## Şapka: karenin opak tepesinden hat_rows satır (kafa etiketli pikseller) ayrı parça, kesik kırmızısı YOK.
	if hat_rows > 0:
		var top: int = img.get_used_rect().position.y
		for y in range(top, mini(top + hat_rows, h)):
			for x in w:
				if lab[y * w + x] == P_HEAD:
					lab[y * w + x] = P_HAT
					count[P_HEAD] -= 1
					count[P_HAT] += 1
	## Çok küçük parça (4 px altı) gövdeye katılır - tek piksel kırıntı uçmasın.
	for i in lab.size():
		if lab[i] >= 0 and count[lab[i]] < 5:
			lab[i] = P_TORSO
	_split_head_components(lab, w, h)
	_tops.resize(_n_labels)
	_tops.fill(9999)
	for i in lab.size():
		if lab[i] >= 0:
			_tops[lab[i]] = mini(_tops[lab[i]], floori(float(i) / float(w)))
	return lab


## Kafa etiketinin kopuk parçaları (8 komşu): en büyüğü kafa; kanat/pelerin parçasına değen kanada katılır; kalan >= 5 px
## olanlar AYRI aksesuar (Seraphine halkası gibi) - karaktere özel ayar gerekmez.
func _split_head_components(lab: PackedInt32Array, w: int, h: int) -> void:
	_n_labels = N_PARTS
	var seen := PackedByteArray()
	seen.resize(w * h)
	var comps: Array = []
	for i in lab.size():
		if lab[i] != P_HEAD or seen[i] == 1:
			continue
		var comp := PackedInt32Array()
		var stack: Array[int] = [i]
		seen[i] = 1
		while not stack.is_empty():
			var k: int = stack.pop_back()
			comp.append(k)
			var kx: int = k % w
			var ky: int = floori(float(k) / float(w))
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx: int = kx + dx
					var ny: int = ky + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var nk: int = ny * w + nx
					if seen[nk] == 0 and lab[nk] == P_HEAD:
						seen[nk] = 1
						stack.append(nk)
		comps.append(comp)
	comps.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() > b.size())
	for ci in range(1, comps.size()):
		var comp: PackedInt32Array = comps[ci]
		var side := -1
		for k in comp:
			var kx: int = k % w
			var ky: int = floori(float(k) / float(w))
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx: int = kx + dx
					var ny: int = ky + dy
					if nx >= 0 and ny >= 0 and nx < w and ny < h:
						var o: int = lab[ny * w + nx]
						if o == P_SIDE_L or o == P_SIDE_R:
							side = o
		var new_id: int
		if side >= 0:
			new_id = side
		elif comp.size() >= 5:
			new_id = _n_labels
			_n_labels += 1
		else:
			continue
		for k in comp:
			lab[k] = new_id


func _interior(img: Image, x: int, y: int) -> bool:
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx < 0 or ny < 0 or nx >= img.get_width() or ny >= img.get_height() or img.get_pixel(nx, ny).a < 0.5:
			return false
	return true


## Ten pikselleri solgun (yeşilimsi gri); with_stains: yüze 1 pıhtı + aşağı damla, 1 küçük pıhtı.
func _deaden(img: Image, with_stains: bool) -> void:
	var skin: Array[Vector2i] = []
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.5 or c.h > 0.12 or c.s < 0.15 or c.s > 0.7 or c.v < 0.42:
				continue
			var l: float = c.get_luminance()
			img.set_pixel(x, y, c.lerp(Color(l * 0.94, l * 1.03, l * 0.97, c.a), 0.6))
			skin.append(Vector2i(x, y))
	if not with_stains:
		return
	var inner: Array[Vector2i] = []
	for p in skin:
		if _interior(img, p.x, p.y):
			inner.append(p)
	if inner.is_empty():
		return
	var p0: Vector2i = inner[_rng.randi() % inner.size()]
	img.set_pixel(p0.x, p0.y, CLOT)
	var p1: Vector2i = p0 + Vector2i(1 if _rng.randf() < 0.5 else -1, 0)
	if _interior(img, p1.x, p1.y):
		img.set_pixel(p1.x, p1.y, CLOT)
	for d in _rng.randi_range(1, 2):
		if _interior(img, p0.x, p0.y + d + 1):
			img.set_pixel(p0.x, p0.y + d, FRESH)
	var p2: Vector2i = inner[_rng.randi() % inner.size()]
	if Vector2(p2).distance_to(Vector2(p0)) > 2.5:
		img.set_pixel(p2.x, p2.y, CLOT)


func _is_cut(lab: PackedInt32Array, x: int, y: int, id: int, w: int, h: int) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx < 0 or ny < 0 or nx >= w or ny >= h:
			continue
		var o: int = lab[ny * w + nx]
		if o < 0 or o == id:
			continue
		## Parça başına TEK güdük (her yanı kırmızı kutu olmasın): kafa alt / gövde boyun / bacak üst / kol omuz.
		if (id == P_HEAD and o == P_TORSO) or (id == P_TORSO and o == P_HEAD):
			return true
		if (id == P_LEG_L or id == P_LEG_R) and o == P_TORSO:
			return true
		if (id == P_ARM_L or id == P_ARM_R) and o == P_TORSO and y <= _tops[id] + 1:
			return true
	return false


func _build_parts(img: Image, lab: PackedInt32Array, ref: Vector2) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for id in _n_labels:
		var r := Rect2i()
		var any := false
		for y in h:
			for x in w:
				if lab[y * w + x] == id:
					r = Rect2i(x, y, 1, 1) if not any else r.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
					any = true
		if not any:
			continue
		var pi := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if lab[y * w + x] != id:
					continue
				var c: Color = img.get_pixel(x, y)
				if _is_cut(lab, x, y, id, w, h):
					c = CUT
				pi.set_pixel(x - r.position.x, y - r.position.y, c)
		if id == P_HEAD:
			_deaden(pi, true)
		elif id in [P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R]:
			_deaden(pi, false)
		var center := Vector2(r.position) + Vector2(r.size) * 0.5
		var b := _new_body(pi, Vector2(center.x - ref.x, 0.0), ref.y - center.y)
		var nat: Vector2 = NATURAL[id] if id < NATURAL.size() else Vector2.UP
		var dir: Vector2
		var speed: float
		var vz: float
		if _mode == Mode.HIT:
			## Öldürücü darbenin TERSİNE (hit_dir = saldırgandan kurbana): ±63° koni içinde RASTGELE yön ve uzaklık.
			dir = _hit_dir.rotated(_rng.randf_range(-1.1, 1.1))
			speed = _rng.randf_range(18.0, 68.0)
			vz = _rng.randf_range(45.0, 90.0)
		else:
			dir = nat.normalized().rotated(_rng.randf_range(-0.4, 0.4))
			speed = _rng.randf_range(30.0, 52.0)
			vz = _rng.randf_range(70.0, 100.0)
		match id:
			P_HEAD:
				vz += 10.0
			P_TORSO:
				speed *= 0.35
				vz *= 0.55
			P_LEG_L, P_LEG_R:
				vz *= 0.65
		if id == P_HAT or id >= N_PARTS: ## şapka / halka: hafif, yükseğe uçar
			speed = _rng.randf_range(20.0, 50.0)
			vz = _rng.randf_range(85.0, 115.0)
		b["v"] = dir * speed
		b["vz"] = vz
		b["leak"] = 3.0 if id == P_TORSO else 2.0
		_bodies.append(b)


func _new_body(img: Image, p: Vector2, z: float) -> Dictionary:
	var texs: Array = []
	var sizes: Array = []
	var cur := img.duplicate() as Image
	for q in 4:
		texs.append(ImageTexture.create_from_image(cur))
		sizes.append(Vector2(cur.get_size()))
		cur = cur.duplicate() as Image
		cur.rotate_90(CLOCKWISE)
	return {"texs": texs, "sizes": sizes, "p": p, "z": z, "v": Vector2.ZERO, "vz": 0.0,
		"rot": 0.0, "spin": _rng.randf_range(9.0, 16.0) * (1.0 if _rng.randf() < 0.5 else -1.0),
		"air": true, "rest": false, "leak": 0.0}


# ---------------------------------------------------------------- ortak organ seti + kan

static func organ_image(kind: String) -> Image:
	var spec: Array = ORGANS[kind]
	var rows: Array = spec[0]
	var cols: Array = spec[1]
	var fw: int = String(rows[0]).length()
	var fh: int = rows.size()
	var img := Image.create(fw + 2, fh + 2, false, Image.FORMAT_RGBA8)
	for y in fh:
		var row: String = rows[y]
		for x in fw:
			var ch: String = row[x]
			if ch == ".":
				continue
			img.set_pixel(x + 1, y + 1, cols["abc".find(ch)])
	## 1 px bordo kontur (8 komşu)
	var out := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				continue
			var near := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := x + dx
					var ny := y + dy
					if nx >= 0 and ny >= 0 and nx < img.get_width() and ny < img.get_height() and img.get_pixel(nx, ny).a > 0.0:
						near = true
			if near:
				out.set_pixel(x, y, BONE_OUTLINE if kind == "kemik" else OUTLINE)
	return out


func _spawn_organs() -> void:
	var list: Array[String] = ORGAN_LIST_HIT if _mode == Mode.HIT else ORGAN_LIST_BOOM
	for i in list.size():
		var b := _new_body(organ_image(list[i]), Vector2(_rng.randf_range(-2.0, 2.0), 0.0), TORSO_Z - 1.0)
		var dir: Vector2
		if _mode == Mode.HIT:
			dir = _hit_dir.rotated(_rng.randf_range(-1.0, 1.0))
		else:
			dir = Vector2.from_angle(TAU * (float(i) + _rng.randf_range(-0.3, 0.3)) / float(list.size()))
		b["v"] = dir * _rng.randf_range(18.0, 46.0)
		b["vz"] = _rng.randf_range(40.0, 80.0)
		b["leak"] = 1.0 if list[i] != "kemik" else 0.0
		_bodies.append(b)


func _spawn_drops() -> void:
	var n: int = 8 if _mode == Mode.HIT else 12
	for i in n:
		var dir: Vector2
		if _mode == Mode.HIT:
			dir = _hit_dir.rotated(_rng.randf_range(-0.8, 0.8))
		else:
			dir = Vector2.from_angle(_rng.randf() * TAU)
		_drops.append({"p": Vector2(_rng.randf_range(-3.0, 3.0), 0.0), "z": TORSO_Z + _rng.randf_range(-3.0, 3.0),
			"v": dir * (_rng.randf_range(35.0, 85.0) if _mode == Mode.HIT else _rng.randf_range(25.0, 65.0)),
			"vz": _rng.randf_range(20.0, 75.0)})


func _splat(p: Vector2, big: bool) -> void:
	## Tek piksel benek YOK (parazit gibi durur): en küçük leke 3x3 artı, iri lekeye en çok 1 uydu.
	var discs: Array = [[Vector2.ZERO, _rng.randi_range(1, 2) if big else 1]]
	if big and _rng.randf() < 0.5:
		discs.append([Vector2(_rng.randi_range(-3, 3), _rng.randi_range(-2, 2)), 1])
	_decals.append({"p": p.round(), "r": 0.0, "max": 0.0, "grow": 0.0, "discs": discs})


# ---------------------------------------------------------------- fizik

func _step(dt: float) -> void:
	_t += dt
	for b: Dictionary in _bodies:
		if b["rest"]:
			continue
		b["vz"] -= GRAV * dt
		b["z"] += b["vz"] * dt
		b["p"] += b["v"] * dt
		if b["air"]:
			b["rot"] += b["spin"] * dt
		if b["z"] <= 0.0:
			b["z"] = 0.0
			if b["vz"] < -45.0:
				b["vz"] = -b["vz"] * 0.32
				b["v"] *= 0.5
				b["spin"] *= 0.5
				_splat(b["p"], true)
			else:
				b["vz"] = 0.0
				b["air"] = false
				var sp: float = maxf((b["v"] as Vector2).length() - 240.0 * dt, 0.0)
				if sp <= 0.5:
					b["rest"] = true
					if b["leak"] > 0.0:
						_decals.append({"p": (b["p"] as Vector2).round(), "r": 0.0, "max": b["leak"], "grow": 2.5, "discs": []})
				else:
					b["v"] = (b["v"] as Vector2).normalized() * sp
	for i in range(_drops.size() - 1, -1, -1):
		var d: Dictionary = _drops[i]
		d["vz"] -= GRAV * dt
		d["z"] += d["vz"] * dt
		d["p"] += d["v"] * dt
		if d["z"] <= 0.0:
			_splat(d["p"], false)
			_drops.remove_at(i)
	for dc: Dictionary in _decals:
		if dc["max"] > 0.0 and dc["r"] < dc["max"]:
			dc["r"] = minf(dc["r"] + dc["grow"] * dt, dc["max"])


# ---------------------------------------------------------------- çizim (her şey tam sanat pikselinde)

func _alpha() -> float:
	if _t < fade_at:
		return 1.0
	var k: float = clampf((_t - fade_at) / fade_len, 0.0, 1.0)
	return 1.0 - ceilf(k * 4.0) / 4.0


func _ellipse(c: Vector2, rx: int, ry: int, col: Color) -> void:
	var cc := c.round()
	if rx <= 0:
		draw_rect(Rect2(cc, Vector2.ONE), col)
		return
	for dy in range(-ry, ry + 1):
		var k: float = 1.0 - pow(float(dy) / (float(ry) + 0.5), 2.0)
		var hw: int = int(floorf(float(rx) * sqrt(maxf(k, 0.0)) + 0.5))
		draw_rect(Rect2(cc.x - hw, cc.y + dy, 2 * hw + 1, 1), col)


func _draw() -> void:
	if _t < 0.0:
		return
	var a := _alpha()
	if a <= 0.0:
		return
	var blood_d := Color(BLOOD_D, 0.9 * a)
	for dc: Dictionary in _decals:
		if dc["max"] > 0.0:
			var r: int = int(dc["r"])
			if r >= 1:
				_ellipse(dc["p"], r, maxi(int(r * 0.6), 1), blood_d)
		for dsc: Array in dc["discs"]:
			var rr: int = dsc[1]
			_ellipse((dc["p"] as Vector2) + (dsc[0] as Vector2), rr, rr, blood_d)
	## Havadaki parçaların gölgesi
	for b: Dictionary in _bodies:
		if b["z"] > 0.5:
			var sz: Vector2 = b["sizes"][0]
			var rx: int = maxi(int(maxf(sz.x, sz.y) * 0.3), 1)
			_ellipse(b["p"], rx, maxi(int(rx * 0.5), 1), Color(0, 0, 0, 0.2 * a * clampf(1.0 - b["z"] / 60.0, 0.4, 1.0)))
	## Parçalar: zemin y'sine göre sıralı (önde olan üstte)
	var order: Array = _bodies.duplicate()
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["p"].y < q["p"].y)
	var mod := Color(1, 1, 1, a)
	for b: Dictionary in order:
		var q: int = posmod(int(roundf(b["rot"] / (PI * 0.5))), 4)
		var sz: Vector2 = b["sizes"][q]
		var c: Vector2 = (b["p"] as Vector2) + Vector2(0.0, -b["z"])
		draw_texture(b["texs"][q], (c - sz * 0.5).round(), mod)
	## Uçan kan damlaları: hız yönünde 2 px kısa çizgi
	for d: Dictionary in _drops:
		var hp: Vector2 = ((d["p"] as Vector2) + Vector2(0.0, -d["z"])).round()
		var vel := Vector2((d["v"] as Vector2).x, (d["v"] as Vector2).y - d["vz"])
		var tail: Vector2 = (hp - vel.normalized()).round()
		draw_rect(Rect2(tail, Vector2.ONE), Color(BLOOD, a))
		draw_rect(Rect2(hp, Vector2.ONE), Color(BLOOD_L, a))
	## Patlama anı: gövde ortasında kısa, bantlı kırmızı püskürme
	if _t < 0.16:
		var k: float = _t / 0.16
		var al: float = 0.85 if k < 0.4 else (0.5 if k < 0.7 else 0.25)
		var off: Vector2 = _hit_dir * 3.0 if _mode == Mode.HIT else Vector2.ZERO
		var r: int = int(lerpf(3.0, 9.0, k))
		_ellipse(Vector2(0.0, -TORSO_Z) + off, r, r, Color(BLOOD_L, al))
