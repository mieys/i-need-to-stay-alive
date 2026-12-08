extends "res://tools/fx_bake_src/fx_melek_holy.gd"

const FLASH_TIME := 0.26
const HALO_STEPS := 160


func _draw() -> void:
	pass


func _draw_front() -> void:
	var env: float = _envelope()
	if _t < FLASH_TIME:
		PxCells.glow(_front, BODY_CENTER, 62.0, Color(1.0, 0.98, 0.8, 0.75 * (1.0 - _t / FLASH_TIME)))
	var halo := {}
	var hp: Vector2 = BODY_CENTER + Vector2(0, -36.0)
	for i in range(HALO_STEPS):
		var ha: float = float(i) * TAU / float(HALO_STEPS)
		var shine: float = cos(ha - _t * 5.0)
		PxCells.dot(halo, hp + Vector2(cos(ha) * 15.0, sin(ha) * 5.0), 1, WHITE_GOLD if shine > 0.75 else GOLD)
	PxCells.flush(_front, halo, env)
	for s in _sparkles:
		var k: float = float(s[1]) / float(s[2])
		var cells := {}
		PxCells.plus(cells, s[0], WHITE_GOLD if k < 0.5 else GOLD)
		PxCells.flush(_front, cells, clampf(minf(k / 0.2, (1.0 - k) / 0.4), 0.0, 1.0))
