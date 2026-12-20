extends SceneTree

## Deneme: ağaçtayken custom_viewport atanan katmanı hatasız silmenin yolu (madde 1314)
var vp: SubViewport


func _initialize() -> void:
	_run.call_deferred()


func _case(tag: String, how: Callable) -> void:
	var par := Node2D.new()
	root.add_child(par)
	var l := CanvasLayer.new()
	par.add_child(l)
	l.add_child(Node2D.new())
	l.custom_viewport = vp
	await process_frame
	print("KATMAN ", tag)
	how.call(par, l)
	await process_frame
	await process_frame


func _run() -> void:
	vp = SubViewport.new()
	root.add_child(vp)
	vp.world_2d = root.world_2d
	await _case("H kokten cikar", func(p: Node, _l: Node) -> void:
		root.remove_child(p)
		p.free())
	await _case("I kok vp'ye geri", func(p: Node, l: CanvasLayer) -> void:
		l.custom_viewport = root
		p.queue_free())
	await _case("J katmani once cikar", func(p: Node, l: CanvasLayer) -> void:
		p.remove_child(l)
		l.free()
		p.queue_free())
	var par := Node2D.new()
	root.add_child(par)
	var l2 := CanvasLayer.new()
	par.add_child(l2)
	par.remove_child(l2)
	l2.custom_viewport = vp
	par.add_child(l2)
	await process_frame
	print("KATMAN K cikar-ata-ekle sonra sil")
	par.queue_free()
	await process_frame
	await process_frame
	print("KATMAN bitti")
	quit(0)
