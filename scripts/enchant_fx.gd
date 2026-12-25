extends RefCounted


const ExplosionScene := preload("res://scenes/fx_korsan_explosion.tscn")
const ChainScene := preload("res://scenes/fx_lightning_chain.tscn")
const StormStrikeScene := preload("res://scenes/fx_storm_strike.tscn")
const FloatingTextScene := preload("res://scenes/floating_text.tscn")
const PixelDraw := preload("res://scripts/pixel_draw.gd")
const PixelFxScript := preload("res://scripts/fx_enchant_pixel.gd")
const ParticleTrail := preload("res://scripts/fx_particle_trail.gd")
const ENCHANT_AREA_PATH := "res://scripts/enchant_area.gd"
const POISON_DRIP_PATH := "res://scripts/poison_drip_fx.gd"
const CHAKRAM_PROJ_PATH := "res://scripts/boomerang_projectile.gd"
const KATANA_SWING_PATH := "res://scripts/katana_swing.gd"
const UCAN_LES_PATH := "res://scripts/fx_ucan_les.gd"
const SpriteFxScript := preload("res://scripts/fx_enchant_sprite.gd")
const EnchantLayer := preload("res://scripts/enchant_layer.gd")
const SekmeSoundScript := preload("res://scripts/sekme_sound.gd")


static func play(tree: SceneTree, kind: String, pos: Vector2, data: Dictionary = {}) -> void:
	if kind == "sprite" and SpriteFxScript.over_budget(data):
		return
	spawn(tree, kind, pos, data)
	if NetworkManager.net_active(tree.current_scene):
		if kind == "area" or kind == "area_end":
			NetworkManager.broadcast_enchant_area.rpc(kind, pos, data)
		else:
			NetworkManager.broadcast_enchant_fx.rpc(kind, pos, data)


static func spawn(tree: SceneTree, kind: String, pos: Vector2, data: Dictionary = {}) -> void:
	if tree == null or tree.current_scene == null:
		return
	var root: Node = tree.current_scene
	match kind:
		"explosion":
			var ex: Node2D = ExplosionScene.instantiate() as Node2D
			root.add_child(ex)
			EnchantLayer.apply(ex)
			ex.global_position = pos
			if ex.has_method("setup"):
				ex.setup(float(data.get("radius", 80.0)), Color(data.get("color", Color(1.0, 0.6, 0.2))))
		"chain":
			var ch: Node2D = ChainScene.instantiate() as Node2D
			root.add_child(ch)
			EnchantLayer.apply(ch)
			if ch.has_method("setup_positions"):
				ch.setup_positions(pos, Vector2(data.get("to", pos)))
			if data.has("color"):
				ch.modulate = Color(data["color"])
		"bolt":
			var bolt: Node2D = StormStrikeScene.instantiate() as Node2D
			bolt.set("warn_time", float(data.get("warn", 0.05)))
			bolt.set("play_sounds", bool(data.get("sound", false)))
			root.add_child(bolt)
			EnchantLayer.apply(bolt)
			bolt.global_position = pos
		"burst":
			EnchantLayer.apply(PixelDraw.spawn_burst(root, pos, str(data.get("palette", "spark")), int(data.get("count", 14)),
				float(data.get("speed", 140.0)), float(data.get("life", 0.5))))
		"bursts":
			for pt in data.get("points", []):
				EnchantLayer.apply(PixelDraw.spawn_burst(root, Vector2(pt), str(data.get("palette", "spark")), int(data.get("count", 8)),
					float(data.get("speed", 90.0)), float(data.get("life", 0.35))))
			if float(data.get("radius", 0.0)) > 0.0:
				for pt in data.get("points", []):
					spawn(tree, "ring", Vector2(pt), {"radius": float(data["radius"]), "color": Color(data.get("color", Color.WHITE)), "duration": 0.3})
		"text":
			var ft: Node2D = FloatingTextScene.instantiate() as Node2D
			root.add_child(ft)
			ft.global_position = pos + Vector2(0.0, -42.0)
			if ft.has_method("setup"):
				ft.setup(str(data.get("text", "")), Color(data.get("color", Color.WHITE)))
		"ring", "wave", "holy", "slam", "spark_ring":
			var px := Node2D.new()
			px.set_script(PixelFxScript)
			px.set("kind", kind)
			px.set("radius", float(data.get("radius", 80.0)))
			px.set("color", Color(data.get("color", Color.WHITE)))
			px.set("duration", float(data.get("duration", 0.45)))
			root.add_child(px)
			px.global_position = pos
		"area":
			var area_script: GDScript = load(ENCHANT_AREA_PATH) as GDScript
			area_script.spawn(tree, str(data.get("area", "")), pos, data, false)
		"area_end":
			var area_script2: GDScript = load(ENCHANT_AREA_PATH) as GDScript
			area_script2.end_by_id(str(data.get("id", "")))
		"poison_leap":
			var drip_script: GDScript = load(POISON_DRIP_PATH) as GDScript
			drip_script.leap(tree, pos, Vector2(data.get("to", pos)), float(data.get("time", 0.28)))
		"katana_cut":
			(load(KATANA_SWING_PATH) as GDScript).call("spawn_wide", root, pos, data)
		"ucan_les":
			(load(UCAN_LES_PATH) as GDScript).call("apply_net", tree, pos, data)
		"chakram_saw", "chakram_leg", "chakram_back":
			(load(CHAKRAM_PROJ_PATH) as GDScript).call("apply_net", kind, pos, data)
		"sprite":
			if bool(data.get("sekme", false)):
				SekmeSoundScript.play(tree, pos)
			SpriteFxScript.spawn(tree, pos, data)
		"tiles":
			var to: Vector2 = Vector2(data.get("to", pos))
			var step: float = maxf(4.0, float(data.get("step", 18.0)))
			var n: int = maxi(1, int(ceil(pos.distance_to(to) / step)))
			var d2: Dictionary = data.duplicate()
			for i in range(n + 1):
				var q: Vector2 = pos.lerp(to, float(i) / float(n))
				if bool(data.get("jitter", false)):
					d2["rot"] = float(data.get("rot", 0.0)) + (float(i % 3) - 1.0) * 0.2
				SpriteFxScript.spawn(tree, q, d2)


static func apply_projectile_look(proj: Node2D, look: Dictionary) -> void:
	if proj == null or look.is_empty():
		return
	if look.has("tint"):
		proj.modulate = Color(look["tint"])
	if look.has("scale"):
		proj.scale *= float(look["scale"])
	if look.has("trail"):
		ParticleTrail.attach(proj, str(look["trail"]))
	if look.has("pierce"):
		proj.set_meta("visual_pierce", int(look["pierce"]))
	if look.has("art_tier") and proj.has_method("set_art_tier"):
		proj.call("set_art_tier", int(look["art_tier"]))
	if look.has("home_id"):
		proj.set_meta("home_id", int(look["home_id"]))
	if look.has("life") and "_extra_life" in proj:
		proj.set("_extra_life", float(look["life"]))
	if look.has("apex_pause") and "apex_pause" in proj:
		proj.set("apex_pause", float(look["apex_pause"]))
	for k in (look.get("props", {}) as Dictionary):
		if k in proj:
			proj.set(k, look["props"][k])
	if look.has("spin_mult") and "spin_speed_deg" in proj:
		proj.set("spin_speed_deg", float(proj.get("spin_speed_deg")) * float(look["spin_mult"]))
	if look.has("elara"):
		ElaraFx.style_projectile(proj, int(look["elara"]))
	if look.has("surge"):
		preload("res://scripts/buyucu_fx.gd").style_surge_projectile(proj)
