extends RefCounted


const SCALE := 0.7
const NET_KEY := "hit_mult"
const ENABLED := false


static func apply(fx: Node) -> void:
	if not ENABLED and fx is CanvasItem:
		(fx as CanvasItem).visible = false
