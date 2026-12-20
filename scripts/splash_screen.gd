extends Control


const NEXT_SCENE := "res://scenes/main_menu.tscn"
const REQUIRED_NATIVE := {
	&"EnemyWorld": "libenemyworld.windows.template_release.x86_64.dll",
	&"EOSGMultiplayerPeer": "libeosg.windows.template_release.x86_64.dll, EOSSDK-Win64-Shipping.dll, xaudio2_9redist.dll",
}

@onready var background: ColorRect = $Background


func _ready() -> void:
	if _show_missing_files_if_any():
		return
	_go_to_main_menu.call_deferred()


func _dlls_present_beside_exe(missing: Array[String]) -> bool:
	var dir: String = OS.get_executable_path().get_base_dir()
	for group: String in missing:
		for dll: String in group.split(", "):
			if not FileAccess.file_exists(dir.path_join(dll)):
				return false
	return true


func _show_missing_files_if_any() -> bool:
	if not (OS.has_feature("windows") or OS.has_feature("android")):
		return false
	var android: bool = OS.has_feature("android")
	var missing: Array[String] = []
	for cls: StringName in REQUIRED_NATIVE:
		if not ClassDB.class_exists(cls):
			missing.append(str(cls) if android else str(REQUIRED_NATIVE[cls]))
	if missing.is_empty():
		return false
	background.color = Color(0.08, 0.05, 0.03, 1.0)
	var boot: Node = get_node_or_null("/root/BootScreen")
	if boot:
		boot.call("dismiss")
	var label := Label.new()
	if android:
		label.text = "Oyunun bazı parçaları bu telefonda yüklenemedi!\n\nOyunu güncel APK ile kaldırıp yeniden yüklemeyi dene;\n" \
				+ "düzelmezse bu ekranın görüntüsünü geliştiriciye gönder.\n\nYüklenemeyenler:\n" + "\n".join(missing)
	elif _dlls_present_beside_exe(missing):
		label.text = "Oyunun bazı parçaları yüklenemedi!\n\nDosyalar yerinde ama bilgisayarda Microsoft Visual C++ (x64)\n" \
				+ "eksik olabilir. \"vc_redist.x64.exe\" kurup oyunu yeniden aç.\n\nYüklenemeyenler:\n" + "\n".join(missing)
	else:
		label.text = "Oyun dosyaları eksik!\n\nOyunun .exe dosyasını tek başına değil, yanındaki .dll dosyalarıyla birlikte\n" \
				+ "(klasörün tamamını) kopyalaman ya da indirmen gerekiyor.\n\nEksik olanlar:\n" + "\n".join(missing)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 32)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 80)
	add_child(label)
	var quit_btn := Button.new()
	quit_btn.text = "Çıkış"
	quit_btn.add_theme_font_size_override("font_size", 32)
	quit_btn.custom_minimum_size = Vector2(260, 64)
	quit_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	quit_btn.position.y -= 120.0
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	add_child(quit_btn)
	push_error("Eksik yerel kütüphaneler: " + ", ".join(missing))
	return true


func _go_to_main_menu() -> void:
	get_tree().change_scene_to_file(NEXT_SCENE)
