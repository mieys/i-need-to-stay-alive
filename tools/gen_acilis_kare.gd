extends SceneTree


const OUT := "res://assets/ui/acilis/acilis_ilk_kare.png"


func _initialize() -> void:
	var art: GDScript = load("res://scripts/boot_art.gd")
	var err: int = art.frame(0).save_png(OUT)
	print("acilis_ilk_kare: ", error_string(err))
	quit()
