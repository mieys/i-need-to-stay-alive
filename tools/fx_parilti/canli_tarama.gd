extends SceneTree

## TÜM EFEKTLERE PARILTI - CANLI TARAMA (2026-11-20, kullanıcı: "bazı efektler görünmüyor listede veya hiç önizlenemiyor"): sahne dosyası
## taraması kodla kurulan efektleri (fx_oneshot_sprite, fx_animation, *_sheet ...) ve sahibine bağlı efektleri kaçırıyordu. Burada GERÇEK
## oyunda her şey KULLANILIR ve o sırada sahneye eklenen her efekt sprite'ı kaydedilir:
##   karakter Q/E/R (temel + o yuvanın TÜM evrimleri), her silah (efsun dahil, kuklalara ateş), her ruhani yetenek (F), her ruhani eşya (satın al,
##   kuklalarla 3 sn dövüş + bir hasar, sat).
## Her kullanımda 4 anda AYNI KARENİN iki hali çekilir: parıltısız, sonra izlenen sprite'lara scripts/fx_glow_auto.gd malzemesi takılıp bir kare
## sonra parıltılı (sonra geri alınır) -> out/canli/img/<kullanım>.png (sol şu an / sağ parıltılı) + out/canli/tarama.json:
##   kullanimlar: [{id, grup, ad, parcalar: [anahtar...]}], parcalar: {anahtar: {tur, malzemeli, uygun, dosya}}
## Parça anahtarı: efektin kök sahnesi (fx_x) ya da sahnesiz kökün betiği; genel yardımcı betiklerde (fx_oneshot_sprite ...) + ":" + doku adı.
## Çalıştırma: canli_run.ps1 (gizli masaüstü, yalıtılmış APPDATA). Ortam: CT_CHARS=1,2 / CT_PARTS=karakter,silah,ruhani,esya (varsayılan hepsi).

const ALL_CHARS: Array = [1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15]
const ALL_WEAPONS: Array = ["dagger", "fire_staff", "lightning_staff", "tabanca", "tuftuf", "tufek", "arcane", "yay", "crossbow", "boomerang", "buz_asasi", "fisek", "pence", "topuz", "uzunkilic", "gokkusagi", "mizrak", "yinyang", "pompali", "makineli"]
const DUMMY_ROSTER: Array = ["slime1", "zombie1", "zombie2", "iskelet2", "ork1"]
const SHOT_TIMES: Array[float] = [0.05, 0.15, 0.3, 0.5, 0.8, 1.2]
const GENERIC_SCRIPTS: Array[String] = ["fx_oneshot_sprite", "fx_animation", "fx_animation_sequence", "fx_pixel_burst", "fx_buyucu_sheet",
	"fx_matthew_sheet", "fx_evo_burst", "fx_evo_loop", "fx_ring", "fx_slash", "fx_enchant_sprite", "fx_enchant_pixel", "fx_enemy_ability",
	"fx_hit_blood", "fx_particle_trail", "fx_projectile_orb", "item_trigger_fx_base"]
const CROP := Vector2i(480, 300) ## oyuncunun çevresi, 1:1 (yarım boy küçültme yok - parıltı pikseli görünsün)

var _gm: Node = null
var _main: Node = null
var _player: Node2D = null
var _dummies: Array = []
var _tracking := false
var _tracked: Array = [] ## [Node, anahtar]
var _seen_ids := {}
var _parts := {} ## anahtar -> {tur, malzemeli, uygun, dosya}
var _uses: Array = []
var _ambient := {} ## boşta bekleme ölçümünde doğan parçalar (ortam) - kullanımlara yazılmaz
var _auto: GDScript = null
var _out := ""


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _boot(char_id: int) -> bool:
	_player = null
	var nm: Node = root.get_node("NetworkManager")
	_gm = root.get_node("GameManager")
	root.get_node("UISound").set("show_fps", false)
	nm.call("disconnect_from_room")
	_gm.call("reset")
	_gm.set("selected_char_id", char_id)
	_gm.set("selected_character", (load("res://scripts/characters.gd") as GDScript).get_def(char_id).get("skill", 1))
	_gm.set("selected_start_weapon", "dagger")
	_gm.set("debug_immortal", true)
	_gm.set("debug_mode_unlocked", true)
	var eski: Node = current_scene
	change_scene_to_file("res://scenes/main.tscn")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or current_scene == eski or current_scene.name != "Main") and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	if current_scene == null or current_scene.name != "Main":
		return false
	_main = current_scene
	_main.set("_run_end_recorded", true)
	_gm.set("run_record_suppressed", true)
	await _wait(2.5)
	var house: Node = _main.get_node_or_null("HouseInterior")
	if house and house.has_method("_do_exit_house"):
		house.call("_do_exit_house")
	await _wait(2.0)
	_player = _main.get_node_or_null("Player") as Node2D
	var spawner: Node = _main.get_node_or_null("EnemySpawner")
	if spawner:
		spawner.set("_spawn_timer", 1.0e9)
	for n: Node in _main.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc != null and (sc.resource_path.ends_with("world_event_manager.gd") or sc.resource_path.ends_with("traveling_merchant.gd")):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var atmo: Node = get_first_node_in_group("atmosphere")
	if atmo:
		atmo.call("debug_set_time", 150.0)
		atmo.call("debug_set_weather", 0)
		atmo.call("debug_set_time_scale", 0.0)
	if _player == null:
		return false
	_player.global_position = Vector2(2440, 1560)
	_player.set("level", 20)
	await _wait(0.8)
	return true


## Silahları bırak (yetenek / ruhani çekiminde hançer vuruşları her kullanıma karışmasın).
func _drop_weapons() -> void:
	while (_player.get("owned_weapon_nodes") as Array).size() > 0:
		_player.call("remove_owned_weapon", 0)
	(_gm.get("owned_weapons") as Array).clear()
	await _wait(0.3)


## Boşta 2 sn: doğan parçalar ortamdır.
func _measure_ambient() -> void:
	_uses.append({"id": "_bos", "grup": "", "ad": "", "parcalar": []})
	_tracking = true
	await _wait(2.0)
	_tracking = false
	await _wait(0.1)
	for k: String in _uses[-1]["parcalar"]:
		_ambient[k] = true
	_uses.pop_back()
	print("ORTAM ", _ambient.keys())


func _spawn_dummies(count: int) -> void:
	for d in _dummies:
		if is_instance_valid(d):
			d.queue_free()
	_dummies.clear()
	var pp: Vector2 = _player.global_position
	for i in range(count):
		var e: Node2D = (load("res://scenes/creatures/enemy_%s.tscn" % DUMMY_ROSTER[i % DUMMY_ROSTER.size()]) as PackedScene).instantiate()
		e.set("speed", 0.0)
		e.set("max_health", 1.0e9)
		_main.add_child(e)
		var a := TAU * float(i) / float(count)
		e.global_position = pp + Vector2(cos(a), sin(a)) * (95.0 + 45.0 * float(i % 2))
		e.set("health", 1.0e9)
		_dummies.append(e)
	await _wait(0.8)


## ------------------------------------------------------------------ izleme
func _on_node_added(n: Node) -> void:
	if not _tracking or not (n is Sprite2D or n is AnimatedSprite2D or n is GPUParticles2D or n is CPUParticles2D or n is Line2D or n is Polygon2D):
		return
	_classify.call_deferred(n)


func _tex_name(n: Node) -> String:
	if n is Sprite2D and (n as Sprite2D).texture:
		var t: Texture2D = (n as Sprite2D).texture
		if t is AtlasTexture and (t as AtlasTexture).atlas:
			t = (t as AtlasTexture).atlas
		return t.resource_path.get_file().get_basename() if t.resource_path != "" else "doku"
	if n is AnimatedSprite2D and (n as AnimatedSprite2D).sprite_frames:
		var sf: SpriteFrames = (n as AnimatedSprite2D).sprite_frames
		if sf.resource_path != "" and not sf.resource_path.contains("::"):
			return sf.resource_path.get_file().get_basename()
		var a := (n as AnimatedSprite2D).animation
		if sf.has_animation(a) and sf.get_frame_count(a) > 0:
			var t2: Texture2D = sf.get_frame_texture(a, 0)
			if t2 is AtlasTexture and (t2 as AtlasTexture).atlas:
				t2 = (t2 as AtlasTexture).atlas
			if t2 and t2.resource_path != "":
				return t2.resource_path.get_file().get_basename()
	return "doku"


## Parça anahtarı ("" = efekt değil: arayüz, yaratık / oyuncu gövdesi, harita).
func _key_of(n: Node) -> String:
	if (n as CanvasItem).get_canvas_layer_node() != null:
		return ""
	var p: Node = n
	while p != null and p != _main and p != root:
		if p == _player or p.is_in_group("enemies") or p.name == "Harita":
			if p == n.get_parent() or p == n:
				return "" if p != _player else "oyuncu_ek:" + _tex_name(n)
			break
		var sp: String = p.scene_file_path
		if sp != "":
			if sp.begins_with("res://scenes/creatures/") or sp.ends_with("/player.tscn") or sp.ends_with("remote_player.tscn"):
				return ""
			return sp.get_file().get_basename()
		var sc: Script = p.get_script()
		if sc != null and sc.resource_path != "":
			var b: String = sc.resource_path.get_file().get_basename()
			if b == "player" or b == "remote_player" or b.begins_with("enemy"):
				return ""
			return b + (":" + _tex_name(n) if GENERIC_SCRIPTS.has(b) else "")
		p = p.get_parent()
	return "doku:" + _tex_name(n)


func _classify(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var key := _key_of(n)
	if key == "":
		return
	var tur := "sprite" if (n is Sprite2D or n is AnimatedSprite2D) else ("parcacik" if (n is GPUParticles2D or n is CPUParticles2D) else "cizgi")
	var has_mat: bool = _auto.call("_has_material", n)
	if not _parts.has(key):
		_parts[key] = {"tur": {}, "malzemeli": 0, "uygun": 0, "dosya": n.scene_file_path}
	var pd: Dictionary = _parts[key]
	(pd["tur"] as Dictionary)[tur] = true
	if tur == "sprite" and not has_mat:
		pd["uygun"] = int(pd["uygun"]) + 1
		_tracked.append([n, key])
	elif has_mat:
		pd["malzemeli"] = int(pd["malzemeli"]) + 1
	var cur: Dictionary = _uses[-1]
	if not (cur["parcalar"] as Array).has(key):
		(cur["parcalar"] as Array).append(key)


## ------------------------------------------------------------------ çekim
func _crop(img: Image) -> Image:
	var xf: Transform2D = root.get_viewport().get_canvas_transform()
	var sp: Vector2 = xf * _player.global_position
	var sz := img.get_size()
	var x := clampi(int(sp.x) - CROP.x / 2, 0, sz.x - CROP.x)
	var y := clampi(int(sp.y) - CROP.y / 2 - 20, 0, sz.y - CROP.y)
	return img.get_region(Rect2i(x, y, CROP.x, CROP.y))


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return _crop(root.get_texture().get_image())


var _diag := {}


func _glow(on: bool) -> int:
	var n := 0
	for t: Array in _tracked:
		if not is_instance_valid(t[0]) or not (t[0] is CanvasItem):
			if on:
				_diag["silinmis"] = int(_diag.get("silinmis", 0)) + 1
			continue
		var node: Node = t[0]
		var ci := node as CanvasItem
		if on:
			if not ci.is_visible_in_tree():
				_diag["gizli"] = int(_diag.get("gizli", 0)) + 1
			if ci.material != null or _auto.call("_has_material", ci):
				_diag["malzemeli"] = int(_diag.get("malzemeli", 0)) + 1
			if ci.material == null and not _auto.call("_has_material", ci):
				var s: float = _auto.call("strength_for", String(t[1]).split(":")[0] + ".tscn")
				var cell: Vector2 = _auto.call("_cell_px", ci)
				if cell == Vector2.ZERO:
					_diag["kare0"] = int(_diag.get("kare0", 0)) + 1
				if s > 0.0 and cell != Vector2.ZERO:
					ci.material = (load("res://scripts/fx_pixel_glow.gd") as GDScript).call("material", cell, false, s)
					ci.set_meta("ct_glow", true)
					n += 1
		elif ci.has_meta("ct_glow"):
			ci.material = null
			ci.remove_meta("ct_glow")
	return n


## Kullanımı kaydeder ve çeker: act = kullanımı başlatan Callable (await edilir).
func _use(id: String, grup: String, ad: String, act: Callable, extra_wait: float = 0.0) -> void:
	_uses.append({"id": id, "grup": grup, "ad": ad, "parcalar": []})
	_tracked.clear()
	_diag = {}
	var base: Image = await _grab()
	_tracking = true
	var t0 := Time.get_ticks_msec()
	await act.call()
	var best_score := -1.0
	var best: Array = []
	for st in SHOT_TIMES:
		while Time.get_ticks_msec() - t0 < int((st + extra_wait) * 1000.0):
			await process_frame
		var a: Image = await _grab()
		var lit := _glow(true)
		var b: Image = await _grab()
		_glow(false)
		var score := _diff(a, base)
		if score > best_score:
			best_score = score
			best = [a, b, lit]
	_tracking = false
	await _wait(0.1)
	if not best.is_empty():
		var pair := Image.create(CROP.x * 2 + 8, CROP.y, false, Image.FORMAT_RGB8)
		pair.fill(Color8(28, 24, 20))
		pair.blit_rect(best[0], Rect2i(Vector2i.ZERO, CROP), Vector2i.ZERO)
		pair.blit_rect(best[1], Rect2i(Vector2i.ZERO, CROP), Vector2i(CROP.x + 8, 0))
		pair.save_png(_out.path_join("img/%s.png" % id))
		_uses[-1]["skor"] = snappedf(best_score, 0.01)
		_uses[-1]["parilti_sprite"] = best[2]
	## Ortam parçaları (boşta beklerken de doğanlar: ev hasarı, kukla korku ifadesi...) bu kullanıma yazılmaz.
	_uses[-1]["parcalar"] = (_uses[-1]["parcalar"] as Array).filter(func(k: String) -> bool: return not _ambient.has(k))
	print("KULLANIM ", id, " parca=", (_uses[-1]["parcalar"] as Array).size(), " skor=", snappedf(best_score, 0.01), " izlenen=", _tracked.size(), " tani=", _diag)


func _diff(a: Image, b: Image) -> float:
	var s := 0.0
	var step := 4
	var n := 0
	for y in range(0, CROP.y, step):
		for x in range(0, CROP.x, step):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			s += absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)
			n += 1
	return s / float(n) * 100.0


func _press(action: String) -> void:
	Input.action_press(action)
	for f in range(4):
		await process_frame
	Input.action_release(action)


func _ready_slot(slot: String) -> void:
	var st_key: String = "skill_state" if slot == "skill" else slot + "_state"
	var tm_key: String = "skill_timer" if slot == "skill" else slot + "_timer"
	_player.set(st_key, "ready")
	_player.set(tm_key, 0.0)
	_player.set("item_shield_max", 300.0)
	_player.set("item_shield_hp", 300.0)
	_player.set("necro_souls", 25)


func _close_toggle(slot: String) -> void:
	var st_key: String = "skill_state" if slot == "skill" else slot + "_state"
	var st: String = str(_player.get(st_key))
	if st == "active" or st == "on":
		await _press(slot)


func _run() -> void:
	await process_frame
	AudioServer.set_bus_mute(0, true)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_auto = load("res://scripts/fx_glow_auto.gd")
	_out = ProjectSettings.globalize_path("res://tools/fx_parilti/out/canli")
	DirAccess.make_dir_recursive_absolute(_out.path_join("img"))
	node_added.connect(_on_node_added)
	var parts_env := OS.get_environment("CT_PARTS")
	var want := func(p: String) -> bool: return parts_env == "" or parts_env.split(",").has(p)
	var chars: Array = ALL_CHARS
	if OS.get_environment("CT_CHARS") != "":
		chars = []
		for t in OS.get_environment("CT_CHARS").split(","):
			chars.append(int(t))
	var CharsScript: GDScript = load("res://scripts/characters.gd")
	var Evo: GDScript = load("res://scripts/skill_evolutions.gd")
	if want.call("karakter"):
		for cid in chars:
			if not await _boot(cid):
				print("BOOTFAIL ", cid)
				continue
			await _drop_weapons()
			await _spawn_dummies(8)
			await _measure_ambient()
			var def: Dictionary = CharsScript.get_def(cid)
			var cname: String = str(def.get("name", cid))
			for evolved in [false, true]:
				if evolved:
					for slot in ["skill", "skill2", "skill3"]:
						for e: Dictionary in Evo.call("slot_list", cid, slot):
							_player.call("apply_skill_evolution", str(e["id"]), true)
				for slot in ["skill", "skill2", "skill3"]:
					var key_l: String = {"skill": "Q", "skill2": "E", "skill3": "R"}[slot]
					var sname: String = str(def.get(slot + "_name", slot))
					_ready_slot(slot)
					await _wait(0.4)
					await _use("c%d_%s%s" % [cid, key_l, "_evo" if evolved else ""], cname,
						"%s %s · %s%s" % [cname, key_l, sname, " (tüm evrimler)" if evolved else ""], _press.bind(slot))
					await _close_toggle(slot)
					await _wait(0.8)
	var needs_misc: bool = want.call("silah") or want.call("ruhani") or want.call("esya")
	if needs_misc and await _boot(2):
		await _drop_weapons()
		await _spawn_dummies(8)
		await _measure_ambient()
		if want.call("silah"):
			var ChestMenu: GDScript = load("res://scripts/chest_menu.gd")
			for k: String in ALL_WEAPONS:
				while (_player.get("owned_weapon_nodes") as Array).size() > 0:
					_player.call("remove_owned_weapon", 0)
				await _wait(0.4)
				(_gm.get("owned_weapons") as Array).clear()
				(_gm.get("owned_weapons") as Array).append((load("res://scripts/enchant_defs.gd") as GDScript).new_weapon_entry(k, 1, 0))
				var wname: String = str(ChestMenu.WEAPON_NAMES.get(k, k))
				await _use("w_" + k, "Silahlar", wname, func() -> void: _player.call("buy_weapon_copy", k, 1), 1.0)
			while (_player.get("owned_weapon_nodes") as Array).size() > 0:
				_player.call("remove_owned_weapon", 0)
		if want.call("ruhani"):
			var Sp: GDScript = load("res://scripts/spiritual_skills.gd")
			for sid: String in Sp.ORDER:
				_gm.set("selected_spiritual", sid)
				_player.set("spirit_state", "ready")
				_player.set("spirit_timer", 0.0)
				await _wait(0.4)
				await _use("s_" + sid, "Ruhani yetenekler", str(Sp.call("get_def", sid).get("name", sid)), _press.bind("skill4"))
				if str(_player.get("spirit_state")) == "active":
					await _press("skill4")
				await _wait(0.8)
		if want.call("esya"):
			var Items: GDScript = load("res://scripts/items.gd")
			(_gm.get("owned_weapons") as Array).append((load("res://scripts/enchant_defs.gd") as GDScript).new_weapon_entry("dagger", 1, 0))
			_player.call("buy_weapon_copy", "dagger", 1)
			await _wait(1.0)
			await _measure_ambient() ## hançerin kendi vuruş parçaları da ortam sayılır (eşya satırlarına karışmasın; silahlar ayrı satırda)
			for ik: String in Items.DEFS.keys():
				while (_gm.get("owned_items") as Array).size() > 0:
					_player.call("sell_owned_item", 0)
				var act := func() -> void:
					_player.call("acquire_item", ik, {}, 0)
					_gm.set("debug_immortal", false)
					_player.call("take_damage", 15.0, null)
					_gm.set("debug_immortal", true)
				await _use("i_" + ik, "Ruhani eşyalar", str(Items.call("item_name", ik)), act, 0.6)
			while (_gm.get("owned_items") as Array).size() > 0:
				_player.call("sell_owned_item", 0)
	var parts_out := {}
	for k: String in _parts:
		var pd: Dictionary = _parts[k]
		parts_out[k] = {"tur": (pd["tur"] as Dictionary).keys(), "malzemeli": pd["malzemeli"], "uygun": pd["uygun"], "dosya": pd["dosya"]}
	var f := FileAccess.open(_out.path_join("tarama.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"kullanimlar": _uses, "parcalar": parts_out}, " "))
	f.close()
	print("CANLI bitti kullanim=", _uses.size(), " parca=", _parts.size())
	quit()
