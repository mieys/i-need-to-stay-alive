extends RefCounted


const TrailShader := preload("res://shaders/particle_trail.gdshader")
const RingShader := preload("res://shaders/melek_holy_ring.gdshader")
const TrailSheet := preload("res://assets/fx/projectile_trails/arcane_c_sheet.png")
const WarmListScript := preload("res://scripts/fx_warmup_list.gd")
const ElaraFxScript := preload("res://scripts/elara_fx.gd")
const HadimeMathScript := preload("res://scripts/hadime_math.gd")
const TalonDashScript := preload("res://scripts/fx_talon_dash.gd")
const TreeCrystalGlowScript := preload("res://scripts/mission_tree_crystal_glow.gd")

const EXTRA_SHADERS: Array[String] = [
	"res://shaders/kalkan_plaka.gdshader",
	"res://scenes/zaman_saat.gdshader",
	"res://scenes/zaman_dunya.gdshader",
	"res://shaders/low_hp_wounds.gdshader",
	"res://shaders/low_hp_screen_mul.gdshader",
	"res://shaders/low_hp_grade.gdshader",
	"res://shaders/low_hp_screen.gdshader",
	"res://shaders/totem_shield_link.gdshader",
	"res://shaders/shaman_aura_perde.gdshader",
	"res://shaders/yumusak_parilti.gdshader",
	"res://shaders/toplamali.gdshader",
	"res://shaders/gorev_altin_ton.gdshader",
	"res://shaders/gorev_karanlik_halka.gdshader",
	"res://shaders/oakley_yildiz_cicegi.gdshader",
	"res://shaders/oakley_toprak_isigi.gdshader",
	"res://shaders/oakley_beden_isigi.gdshader",
	"res://shaders/oakley_agac_aura.gdshader",
	"res://shaders/talon_form.gdshader",
	"res://shaders/talon_form_weapon.gdshader",
	"res://shaders/assasin_ghost.gdshader",
	"res://shaders/assasin_knot.gdshader",
	"res://shaders/ninja_gas.gdshader",
	"res://shaders/ninja_shadow.gdshader",
	"res://shaders/ruh_hali.gdshader",
	"res://shaders/zindan_zemin.gdshader",
	"res://shaders/assasin_passive_echo.gdshader",
	"res://shaders/matthew_ghost_echo.gdshader",
	"res://shaders/buz_donma_dip.gdshader",
	"res://shaders/slime_buff_outline.gdshader",
	"res://scripts/pixie_form_halo.gdshader",
	"res://scripts/pixie_form_body.gdshader",
	"res://shaders/hadime_cukur_palet.gdshader",
	"res://shaders/melek_bond.gdshader",
	"res://shaders/melek_halo_tint.gdshader",
	"res://shaders/matthew_glow.gdshader",
	"res://shaders/fx_pixel_glow.gdshader",
	"res://shaders/matthew_fox_shield.gdshader",
	"res://shaders/lightning_yellow.gdshader",
	"res://shaders/mana_shield.gdshader",
	"res://shaders/shield_dome.gdshader",
	"res://shaders/hit_flash.gdshader",
	"res://shaders/blood_tint.gdshader",
	"res://shaders/gokkusagi_isin.gdshader",
	"res://shaders/gokkusagi_sacilma.gdshader",
	"res://shaders/pembe_cam_duvar.gdshader",
	"res://shaders/pembe_px.gdshader",
	"res://shaders/pembe_isin.gdshader",
	"res://shaders/pembe_disk.gdshader",
	"res://shaders/pembe_disk_iz.gdshader",
	"res://shaders/guclenme_isik.gdshader",
	"res://shaders/guclenme_siluet.gdshader",
]
const COVERED_BUDGET_US := 30000
const COVERED_SHADERS_PER_FRAME := 3
const LOAD_BUDGET_US := 3000
const WARM_LAYER := 100
const WARM_LAYER_BEHIND := -100

static var _held: Array = []
static var _next_path: int = 0
static var _next_shader: int = 0
static var _shader_sources: Array = []
static var _stepper: Callable = Callable()
static var _layer: CanvasLayer = null
static var _crystal_done: bool = false
static var force_covered: bool = false


static func run(host: Node) -> void:
	if host == null or not host.is_inside_tree():
		return
	var layer := CanvasLayer.new()
	layer.layer = WARM_LAYER
	var root := Node2D.new()
	root.modulate = Color(1, 1, 1, 0.01)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(root)
	var quad := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 4), Vector2(0, 4)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	for sh in [TrailShader]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = 1
		mm.set_instance_transform_2d(0, Transform2D(0.0, Vector2(2, 2)))
		mm.set_instance_custom_data(0, Color(0, 0, 0, 0))
		var mmi := MultiMeshInstance2D.new()
		mmi.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mmi.material = mat
		if sh == TrailShader:
			mmi.texture = TrailSheet
		root.add_child(mmi)
	var ring := Node2D.new()
	var ring_mat := ShaderMaterial.new()
	ring_mat.shader = RingShader
	ring_mat.set_shader_parameter("radius1", 2.0)
	ring.material = ring_mat
	ring.draw.connect(func() -> void: ring.draw_rect(Rect2(0, 0, 4, 4), Color.WHITE))
	root.add_child(ring)
	host.add_child(layer)
	host.get_tree().create_timer(0.5).timeout.connect(layer.queue_free)
	_start_background_warmup(host.get_tree())


static func _start_background_warmup(tree: SceneTree) -> void:
	if tree == null or _stepper.is_valid():
		return
	if OS.get_environment("FXW_COLLECT") != "":
		return
	if _shader_sources.is_empty() and _next_shader == 0:
		_shader_sources.append(ElaraFxScript.make_material(0).shader)
		_shader_sources.append(HadimeMathScript.warm_shader())
		_shader_sources.append(TalonDashScript.warm_shader())
		for path in EXTRA_SHADERS:
			if ResourceLoader.exists(path):
				var sh: Shader = load(path) as Shader
				if sh != null:
					_shader_sources.append(sh)
	if _next_shader >= _shader_sources.size() and _next_path >= WarmListScript.PATHS.size() and _crystal_done:
		return
	_stepper = _step.bind(tree)
	tree.process_frame.connect(_stepper)


static func start(tree: SceneTree) -> void:
	_start_background_warmup(tree)


static func adopt(resources: Array) -> void:
	_held.append_array(resources)


static func is_finished() -> bool:
	return not _stepper.is_valid()


static func _step(tree: SceneTree) -> void:
	var t0: int = Time.get_ticks_usec()
	var covered: bool = force_covered or tree.get_node_count_in_group(&"loading_overlay") > 0
	var budget: int = COVERED_BUDGET_US if covered else LOAD_BUDGET_US
	var warmed: int = 0
	while _next_shader < _shader_sources.size():
		_warm_shader(tree, _shader_sources[_next_shader] as Shader)
		_next_shader += 1
		warmed += 1
		if not covered or warmed >= COVERED_SHADERS_PER_FRAME:
			break
	var paths: Array[String] = WarmListScript.PATHS
	while _next_path < paths.size() and Time.get_ticks_usec() - t0 < budget:
		var p: String = paths[_next_path]
		_next_path += 1
		if ResourceLoader.exists(p):
			var r: Resource = load(p)
			if r != null:
				_held.append(r)
	if _next_path >= paths.size() and not _crystal_done:
		_crystal_done = TreeCrystalGlowScript.warm_step()
	if _next_shader >= _shader_sources.size() and _next_path >= paths.size() and _crystal_done:
		tree.process_frame.disconnect(_stepper)
		_stepper = Callable()
		_shader_sources.clear()


static func _warm_shader(tree: SceneTree, sh: Shader) -> void:
	if sh == null or tree.root == null:
		return
	if _layer == null or not is_instance_valid(_layer):
		_layer = CanvasLayer.new()
		_layer.layer = WARM_LAYER_BEHIND
		tree.root.add_child(_layer)
	var n := Node2D.new()
	n.modulate = Color(1, 1, 1, 0.01)
	n.position = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	n.material = mat
	n.draw.connect(func() -> void: n.draw_rect(Rect2(0, 0, 3, 3), Color.WHITE))
	_layer.add_child(n)
	tree.create_timer(0.15).timeout.connect(n.queue_free)
