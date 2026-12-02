extends Node

## EFEKT PARILTISI (madde 800, scripts/fx_glow_auto.gd + scripts/fx_glow_secim.gd): kullanıcının seçim sayfasındaki onay listesi.
##  - parça anahtarı: efekt sahnesinin kökü (fx_x), sahnesiz kökte betik adı, genel yardımcı betikte + ":" doku adı,
##  - ONAY'daki parça parlar (fx_pixel_glow malzemesi, küçük efekt %60 güç), reddedilen parlamaz, kendi malzemesi olana dokunulmaz,
##  - enabled = false iken hiçbir şey parlamaz, dokusu sonradan gelen sprite birkaç kare beklenip yine parlar,
##  - atmosphere.gd node_added kancası FxGlowAuto.queue çağırır (MP'de uzak kopyalar da aynı yoldan doğar).

const Auto := preload("res://scripts/fx_glow_auto.gd")
const Secim := preload("res://scripts/fx_glow_secim.gd")
const PixelGlow := preload("res://shaders/fx_pixel_glow.gdshader")


func _spawn(path: String) -> Node:
	var n: Node = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n


func _first_sprite(root: Node) -> CanvasItem:
	for n: Node in [root] + root.find_children("*", "", true, false):
		if n is Sprite2D or n is AnimatedSprite2D:
			return n
	return null


func test_list_is_users_choice() -> void:
	assert(Secim.ONAY.size() > 100)
	assert(Secim.ONAY.has("fx_sovalye_slash") and Secim.ONAY.has("fx_hadime_curse"))
	assert(not Secim.ONAY.has("fx_blood_splatter") and Secim.RED.has("fx_blood_splatter"))
	for k: String in Secim.RED:
		assert(not Secim.ONAY.has(k))


func test_approved_scene_glows_rejected_does_not() -> void:
	var ok := _spawn("res://scenes/fx_sovalye_slash.tscn")
	var no := _spawn("res://scenes/fx_blood_splatter.tscn")
	var s_ok := _first_sprite(ok)
	var s_no := _first_sprite(no)
	assert(Auto.key_of(s_ok) == "fx_sovalye_slash")
	assert(Auto.key_of(s_no) == "fx_blood_splatter")
	if s_ok.material == null:
		Auto._apply_deferred(s_ok, Auto.RETRY_FRAMES)
	Auto._apply_deferred(s_no, Auto.RETRY_FRAMES)
	assert(s_ok.material is ShaderMaterial and (s_ok.material as ShaderMaterial).shader == PixelGlow)
	assert(s_no.material == null)
	ok.queue_free()
	no.queue_free()


func test_small_effects_are_softer() -> void:
	assert(is_equal_approx(Auto.strength_for("fx_hit_bullet_burst"), Auto.STRENGTH_SMALL))
	assert(is_equal_approx(Auto.strength_for("fx_sovalye_slash"), 1.0))


func test_own_material_untouched_and_switch_off() -> void:
	var fx := _spawn("res://scenes/fx_sovalye_slash.tscn")
	var s := _first_sprite(fx)
	var own := CanvasItemMaterial.new()
	s.material = own
	Auto._apply_deferred(s, Auto.RETRY_FRAMES)
	assert(s.material == own)
	s.material = null
	Auto.enabled = false
	Auto.queue(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(s.material == null)
	Auto.enabled = true
	fx.queue_free()


func test_generic_helper_key_has_texture_name() -> void:
	var holder := Node2D.new()
	holder.set_script(load("res://scripts/fx_enchant_sprite.gd")) ## Node2D kökü, sprite'ı çocuk (efsun sayfası oynatıcısı)
	add_child(holder)
	var sp := Sprite2D.new()
	var tex := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	tex.resource_path = "res://assets/fx/enchant/deneme_frames.png"
	sp.texture = tex
	holder.add_child(sp)
	var k := Auto.key_of(sp)
	assert(k == "fx_enchant_sprite:deneme_frames")
	holder.queue_free()


func test_atmosphere_hook_calls_queue() -> void:
	var src := (load("res://scripts/atmosphere.gd") as GDScript).source_code
	var hook := src.substr(src.find("func _on_node_added"), 400)
	assert(hook.contains("FxGlowAuto.queue(node)"))
