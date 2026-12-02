extends Node

## ÇÖKME DÜZELTMESİ (2026-12-02): "Tutulma" (fx_item_eclipse.gd) donmuş yaratıkları `_mobs`ta tutar; yaratık ölünce (serbest kalınca)
## `_marks` içindeki `m["n"] as Node2D` RELEASE'de serbest nesneye cast ediyordu -> motor çöküyordu (dört oyuncunun dump'ı aynı yerde:
## 2026-12-02 04:49 ve 04:54, MessageQueue -> `_draw` -> `_render` -> `_marks`). Editörde yalnız "Trying to cast a freed object" hatası.
## Kural: kayıtlı nesne önce tipsiz (Variant) alınır, `is_instance_valid` geçince cast edilir. Bu test serbest kalmış yaratıkla
## `_step` / `_marks` / `_exit_tree` / gerçek çizim yolunu koşar (düzeltme geri alınınca aynı hata mesajıyla düşer).

const EclipseScript := preload("res://scripts/fx_item_eclipse.gd")


func _mob(frozen: bool) -> Node2D:
	var gd := GDScript.new()
	gd.source_code = "extends Node2D\nvar is_frozen: bool = %s\nvar _body_radius: float = 10.0\nvar _freeze_status_fx = null\n" % ("true" if frozen else "false")
	gd.reload()
	var n := Node2D.new()
	n.set_script(gd)
	add_child(n)
	return n


func _fx() -> Node2D:
	var holder := Node2D.new()
	add_child(holder)
	var fx: Node2D = EclipseScript.new()
	fx.owner_node = holder
	holder.add_child(fx)
	return fx


func test_marks_step_and_exit_survive_freed_mobs() -> void:
	var live := _mob(false) ## donmamış: _marks çizmeden geçer
	var dead := _mob(true)
	var fx := _fx()
	fx._mobs = [{"n": live, "arrive": 0.0}, {"n": dead, "arrive": 0.0}, {"n": live, "arrive": 0.0}]
	fx._t = 2.0
	dead.free() ## anında serbest (queue_free'nin ertelemesi yok): kayıt artık serbest kalmış nesneyi tutuyor
	fx._marks(fx.BACK, fx)
	fx._marks(fx.TOP, fx)
	fx._step(0.016)
	assert(is_instance_valid(fx), "efekt ayakta")
	fx.get_parent().queue_free() ## _exit_tree de serbest kayıtla koşar
	live.queue_free()
	await get_tree().process_frame


func test_real_draw_path_survives_freed_mobs() -> void:
	var live := _mob(true) ## donmuş: çizim yolu (hilal + halka) gerçek _draw içinde koşar
	var dead := _mob(true)
	var fx := _fx()
	fx._mobs = [{"n": live, "arrive": 0.0}, {"n": dead, "arrive": 0.0}]
	fx._t = 1.7
	dead.free()
	for i in 4:
		fx.queue_redraw()
		fx._back.queue_redraw()
		await get_tree().process_frame
	assert(is_instance_valid(fx), "efekt ayakta (çizim serbest yaratıkta çökmedi)")
	fx.get_parent().queue_free()
	live.queue_free()
	await get_tree().process_frame
