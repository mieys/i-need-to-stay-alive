extends Node

## Oakley "Yıldız Çiçeği" (madde 1447): çiçek + zemin tacı tek materyal, doğum ışık yere varınca (BIRTH_DELAY), bedenden inen ışık + toprakta kayan leke.

const Fx: GDScript = preload("res://scripts/oakley_flower_fx.gd")
const FlowerScript: GDScript = preload("res://scripts/oakley_flower.gd")
const BondScript: GDScript = preload("res://scripts/fx_oakley_flower_bond.gd")
const DepthScript: GDScript = preload("res://scripts/depth_occluders.gd")


class FakeBody extends Node2D:
	var anim: AnimatedSprite2D = null


func _flower(holder: Node) -> Node2D:
	var f := Node2D.new()
	f.set_script(FlowerScript)
	holder.add_child(f)
	f.call("setup", 40.0, "fx_test")
	return f


func test_one_material_drives_sprite_and_quads() -> void:
	var holder := Node2D.new()
	add_child(holder)
	var f: Node2D = _flower(holder)
	await get_tree().process_frame
	var back: Sprite2D = f.get_node("FxBack")
	var front: Sprite2D = f.get_node("FxFront")
	var spr: AnimatedSprite2D = f.get_node("AnimatedSprite2D")
	assert(back.get_index() < spr.get_index() and front.get_index() > spr.get_index(), "hale çiçeğin arkasında, ışıltı önünde")
	var ground: Sprite2D = (f.get("_ground_fx") as Node).get_node("FxGround")
	var mat: ShaderMaterial = back.material
	assert(mat != null and front.material == mat and ground.material == mat and spr.material == mat, "dört çizim tek materyali paylaşır")
	assert(mat.shader.resource_path == "res://shaders/oakley_yildiz_cicegi.gdshader")
	var reds: Array = []
	for q in [ground, back, front]:
		reds.append((q as Sprite2D).texture.get_image().get_pixel(0, 0).r)
	assert(reds[0] < 0.25 and reds[1] > 0.25 and reds[1] < 0.75 and reds[2] > 0.75, "katman kimliği dokunun kırmızısında: %s" % str(reds))
	assert(back.scale == Fx.QUAD_SIZE and back.position == Fx.QUAD_ORIGIN and not back.centered)
	for s in 3:
		var tex: AtlasTexture = spr.sprite_frames.get_frame_texture("stage%d" % s, 0)
		assert(tex.region == Rect2(31.0 * s, 0.0, 31.0, 42.0), "shader hücre ölçüsü 31x42: %s" % str(tex.region))
	holder.queue_free()
	await get_tree().process_frame


func test_growth_changes_stage_without_radius_jump() -> void:
	var f: Node2D = _flower(self)
	f.call("_process", 2.0)
	var mat: ShaderMaterial = f.get("_fx_mat")
	assert(is_equal_approx(float(mat.get_shader_parameter("rad")), Fx.CROWN_R[0]))
	f.call("_process", 3.01)
	assert(int(mat.get_shader_parameter("stage")) == 1 and int(mat.get_shader_parameter("from_stage")) == 0, "büyüme shader'a yazılır")
	assert(is_equal_approx(Fx.crown_radius(0, 1, 0.0), Fx.CROWN_R[0]) and is_equal_approx(Fx.crown_radius(0, 1, Fx.GROW_TIME), Fx.CROWN_R[1]), "taç sıçramadan büyür")
	assert(Fx.crown_radius(-1, 0, 0.0) == 0.0, "doğumda taç sıfırdan açılır")
	f.free()


func test_birth_waits_for_the_ground_light() -> void:
	var f: Node2D = _flower(self)
	f.call("delay_birth")
	var mat: ShaderMaterial = f.get("_fx_mat")
	assert(float(mat.get_shader_parameter("t")) < 0.0 and float(mat.get_shader_parameter("grow")) == 0.0, "ışık varmadan çiçek görünmez")
	assert(float(f.call("get_night_glow_energy")) == 0.0, "görünmeyen çiçek gece ışık saçmaz")
	assert(float(f.get("_pickup_delay_remaining")) > Fx.BIRTH_DELAY, "görünmeden alınamaz")
	f.call("_process", Fx.BIRTH_DELAY + Fx.GROW_TIME + 0.01)
	assert(is_equal_approx(float(mat.get_shader_parameter("grow")), 1.0) and is_equal_approx(float(f.call("get_night_glow_energy")), 1.0), "sonra filizlenir")
	f.free()


func test_bond_runs_down_the_body_then_glides_to_the_flower() -> void:
	var body := FakeBody.new()
	add_child(body)
	body.global_position = Vector2(100.0, 100.0)
	body.anim = AnimatedSprite2D.new()
	body.anim.sprite_frames = load("res://assets/fx/oakley/yildiz_cicek_frames.tres")
	body.anim.animation = &"stage0"
	body.add_child(body.anim)
	var bond := Node2D.new()
	bond.set_script(BondScript)
	add_child(bond)
	var drop := Vector2(150.0, 130.0)
	bond.call("setup", body.global_position, drop, body)
	assert(body.anim.get_node_or_null("OakleyBedenIsigi") != null, "ışık bandı karakterin sprite'ında")
	body.global_position.x = 120.0
	bond.call("_process", 0.3)
	assert(is_equal_approx((bond.get("start_pos") as Vector2).x, 120.0), "ışık toprağa inene kadar yürüyen Oakley'i izler")
	assert(is_equal_approx((bond.get("start_pos") as Vector2).y, 100.0 + DepthScript.FEET_OFFSET), "ışık ayaktan çıkar")
	bond.call("_process", 0.2)
	await get_tree().process_frame
	assert(body.anim.get_node_or_null("OakleyBedenIsigi") == null, "ışık bandı iner ve silinir")
	bond.set("_elapsed", BondScript.BIRTH_DELAY)
	bond.call("_apply")
	assert(bond.global_position.distance_to(drop + Vector2(0.0, Fx.FOOT_Y - 1.0)) < 1.5, "çiçek doğduğunda ışık çiçeğin dibinde: %s" % str(bond.global_position))
	bond.call("_process", BondScript.LIFETIME)
	assert(bond.is_queued_for_deletion())
	body.queue_free()
	await get_tree().process_frame


func test_bond_without_body_starts_at_the_given_point() -> void:
	var bond := Node2D.new()
	bond.set_script(BondScript)
	add_child(bond)
	bond.call("setup", Vector2(10.0, 20.0), Vector2(60.0, 20.0))
	assert(bond.get("start_pos") == Vector2(10.0, 20.0) and bond.get("_overlay") == null, "Hayat Ağacı çiçekleri ağacın dibinden çıkar, beden ışığı yok")
	bond.queue_free()
	await get_tree().process_frame


func test_player_and_network_both_delay_the_flower() -> void:
	var p: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	var n: String = FileAccess.get_file_as_string("res://scripts/network_manager.gd")
	assert(p.contains('flower.call("delay_birth")') and n.contains('flower.call("delay_birth")'), "iki tarafta aynı doğum anı")
	assert(p.contains('"from_body": from_body') and n.contains('extra_data.get("from_body"'), "uzak kopya bedenden mi ağaçtan mı çıktığını bilir")
