extends Node


func test_small_jitter_does_not_swap_overlapping_creatures() -> void:
	if not ClassDB.class_exists("EnemyWorld"):
		return
	var w: Node = ClassDB.instantiate("EnemyWorld")
	add_child(w)
	var holder := Node2D.new()
	add_child(holder)
	var a := Node2D.new()
	var b := Node2D.new()
	holder.add_child(a)
	holder.add_child(b)
	a.position = Vector2(0, 100)
	b.position = Vector2(4, 101)
	for n: Node2D in [a, b]:
		var slot: int = int(w.call("add_enemy", n, null, n.position, {}))
		w.call("set_foot", slot, null, 0.0)
	var top := func() -> Node2D:
		w.call("draw_order", holder, [], PackedFloat32Array())
		var order: Array = w.call("get_last_draw_order")
		return order[order.size() - 1][0]
	assert(top.call() == b, "ayağı aşağıda olan üstte")
	for i in range(8):
		a.position.y = 103.0 if i % 2 == 0 else 99.0
		assert(top.call() == b, "birkaç piksellik itiş kakış sırayı değiştirmez")
	a.position.y = 130.0
	assert(top.call() == a, "belirgin biçimde öne geçen üste çıkar")
	a.position.y = 70.0
	assert(top.call() == b, "belirgin biçimde arkaya geçen alta iner")
	holder.free()
	w.free()
