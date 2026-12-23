extends Node

## Tutulma eşyasının izleri: bir yaratığın donma görseli kendini sildiyse (yaratık alanı hâlâ onu gösterir) betik hatası çıkmamalı,
## sıradaki yaratıklar işlenmeli.

const Eclipse: GDScript = preload("res://scripts/fx_item_eclipse.gd")


class Mob extends Node2D:
	var is_frozen: bool = false
	var _freeze_status_fx: Variant = null


func test_freed_freeze_visual_does_not_stop_the_other_mobs() -> void:
	var first := Mob.new()
	var gone := Node2D.new()
	first._freeze_status_fx = gone
	gone.free()
	var second := Mob.new()
	var alive := Node2D.new()
	alive.visible = false
	second._freeze_status_fx = alive
	add_child(first)
	add_child(second)
	second.add_child(alive)
	var fx: Node2D = Eclipse.new()
	fx.set("_mobs", [{"n": first, "arrive": 0.0}, {"n": second, "arrive": 0.0}])
	fx.call("_step", 0.016)
	assert(alive.visible, "ikinci yaratığın donma görseli güncellenmeli")
	alive.visible = false
	fx.call("_exit_tree")
	assert(alive.visible, "çıkışta görsel geri açılmalı")
	fx.free()
	first.free()
	second.free()
