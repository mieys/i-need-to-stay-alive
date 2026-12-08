extends Control


const ARROW_LENGTH := 22.0
const ARROW_WIDTH := 15.0
const ARROW_FILL := Color(1.0, 0.85, 0.2, 0.95)
const ARROW_OUTLINE := Color(0.1, 0.08, 0.02, 0.85)
const ANCHOR_TOP_OFFSET := 86.0

var _active: bool = false
var _target_pos: Vector2 = Vector2.ZERO
var _player: Node = null
var _remaining: float = 0.0


func _ready() -> void:
	set_process(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func set_target_active(pos: Vector2, active: bool) -> void:
	_target_pos = pos
	_active = active
	if active:
		_remaining = TravelingMerchant.VISIT_DURATION
	queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		return
	if not _player or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _remaining > 0.0:
		_remaining = max(0.0, _remaining - delta)
	queue_redraw()


func _format_countdown(seconds: float) -> String:
	var total: int = int(ceil(seconds))
	return "%d:%02d" % [total / 60, total % 60]


func _draw() -> void:
	if not _active or not _player or not is_instance_valid(_player):
		return
	var dir: Vector2 = (_target_pos - _player.global_position)
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	var anchor: Vector2 = Vector2(get_viewport_rect().size.x * 0.5, ANCHOR_TOP_OFFSET)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var tip: Vector2 = anchor + dir * (ARROW_LENGTH * 0.5)
	var base_l: Vector2 = anchor - dir * (ARROW_LENGTH * 0.5) + perp * (ARROW_WIDTH * 0.5)
	var base_r: Vector2 = anchor - dir * (ARROW_LENGTH * 0.5) - perp * (ARROW_WIDTH * 0.5)
	var tri := PackedVector2Array([tip, base_l, base_r])
	draw_colored_polygon(tri, ARROW_FILL)
	draw_polyline(PackedVector2Array([tip, base_l, base_r, tip]), ARROW_OUTLINE, 2.5)
	var font: Font = ThemeDB.fallback_font
	var label: String = tr("Seyyar Satıcı")
	var label_pos: Vector2 = anchor + Vector2(0.0, ARROW_WIDTH * 0.5 + 18.0)
	var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	draw_string(font, label_pos - Vector2(text_size.x * 0.5, 0.0), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.95, 0.8, 0.95))
	var countdown: String = _format_countdown(_remaining)
	var cd_pos: Vector2 = label_pos + Vector2(0.0, 20.0)
	var cd_size: Vector2 = font.get_string_size(countdown, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_string(font, cd_pos - Vector2(cd_size.x * 0.5, 0.0), countdown,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ARROW_FILL)
