extends Node2D


const MapColorGradeScript := preload("res://scripts/map_color_grade.gd")
const SHADER: Shader = preload("res://shaders/run_kaldirimi.gdshader")
const NightGlowScript := preload("res://scripts/night_glow.gd")
const SHAPES := {
	"sol": {"half": Vector2(80, 36), "center": Vector2(87, 40.5), "tas": preload("res://assets/map/run_kaldirimi/sol_tas.png"), "run": preload("res://assets/map/run_kaldirimi/sol_run.png")},
	"sag": {"half": Vector2(80, 36), "center": Vector2(87, 40.5), "tas": preload("res://assets/map/run_kaldirimi/sag_tas.png"), "run": preload("res://assets/map/run_kaldirimi/sag_run.png")},
	"orta": {"half": Vector2(106, 48), "center": Vector2(113, 52.5), "tas": preload("res://assets/map/run_kaldirimi/orta_tas.png"), "run": preload("res://assets/map/run_kaldirimi/orta_run.png")},
}
const GREAT_KEY := "orta"
const COLOR_NORMAL := Color(0.30, 0.76, 1.0)
const COLOR_GREAT := Color(1.0, 0.70, 0.24)
const COLOR_FOE := Color(1.0, 0.24, 0.20)
const REST_POWER := 0.3
const FLASH_SECONDS := 1.4
const MOTES := 18

var key: String = "sol"
var progress: float = 0.0
var rest_left: float = 0.0
var rest_total: float = 240.0
var foe: bool = false

var _mat: ShaderMaterial = null
var _motes: Node2D = null
var _t: float = 0.0
var _flash: float = 0.0
var _shown: float = 0.0


func setup(p_key: String) -> void:
	key = p_key
	name = "RunKaldirimi_" + p_key


static func half_of(p_key: String) -> Vector2:
	return (SHAPES[p_key] as Dictionary)["half"]


func is_great() -> bool:
	return key == GREAT_KEY


func rune_color() -> Color:
	return COLOR_GREAT if is_great() else COLOR_NORMAL


func _ready() -> void:
	var shape: Dictionary = SHAPES[key]
	var stone: Sprite2D = _layer(shape["tas"], shape["center"])
	stone.material = MapColorGradeScript.plain_material()
	add_child(stone)
	var rune: Sprite2D = _layer(shape["run"], shape["center"])
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("renk", rune_color())
	rune.material = _mat
	add_child(rune)
	_motes = Node2D.new()
	_motes.draw.connect(_draw_motes)
	add_child(_motes)
	NightGlowScript.attach(self, {"color": rune_color(), "radius": half_of(key).x * 0.95, "energy": 0.8, "energy_cap": 0.6})


static func _layer(tex: Texture2D, center: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = -center.floor()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


func get_night_glow_energy() -> float:
	if _flash > 0.0:
		return 1.0
	return 0.0 if rest_left > 0.0 else 0.3 + 0.7 * _shown


func flash() -> void:
	_flash = FLASH_SECONDS


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	_shown = move_toward(_shown, progress, delta * 0.6) if absf(_shown - progress) < 0.5 else progress
	if _mat == null:
		return
	var f: float = _flash / FLASH_SECONDS
	_mat.set_shader_parameter("renk", COLOR_FOE if foe else rune_color())
	if rest_left > 0.0:
		_mat.set_shader_parameter("oran", clampf(1.0 - rest_left / maxf(rest_total, 1.0), 0.0, 1.0))
		_mat.set_shader_parameter("guc", REST_POWER)
		_mat.set_shader_parameter("sonuk", 0.0)
	else:
		_mat.set_shader_parameter("oran", _shown)
		_mat.set_shader_parameter("guc", 1.0)
		_mat.set_shader_parameter("sonuk", 0.5 + 0.12 * sin(_t * 1.8))
	_mat.set_shader_parameter("parla", smoothstep(0.0, 0.6, f))
	_motes.visible = _shown > 0.01 or _flash > 0.0
	if _motes.visible:
		_motes.queue_redraw()


func _draw_motes() -> void:
	var half: Vector2 = half_of(key)
	var power: float = 1.0 if _flash > 0.0 else _shown
	var count: int = roundi(float(MOTES) * power * (1.5 if is_great() else 1.0))
	var col: Color = (COLOR_FOE if foe else rune_color()).lerp(Color.WHITE, 0.35)
	for i in count:
		var a: float = float(i) * 2.399963
		var r: float = 0.3 + 0.55 * fposmod(float(i) * 0.618034, 1.0)
		var k: float = fposmod(_t * 0.55 + float(i) * 0.37, 1.0)
		var at := Vector2(cos(a) * half.x * r, sin(a) * half.y * r - k * 26.0).round()
		col.a = sin(k * PI) * 0.8
		_motes.draw_rect(Rect2(at, Vector2.ONE * (2.0 if i % 3 == 0 else 1.0)), col)
