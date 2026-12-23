extends Node

const PreviewScript: GDScript = preload("res://scripts/menu_character_preview.gd")


class Catcher extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING:
			errors.append(rationale if rationale != "" else code)


func test_preview_measures_without_error_when_the_source_png_is_not_in_the_build() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var sheet := ImageTexture.create_from_image(img)
	sheet.take_over_path("res://tests/yalniz_pakette_olmayan_sayfa.png")
	var at := AtlasTexture.new()
	at.atlas = sheet
	at.region = Rect2(0, 0, 4, 4)
	var c := Catcher.new()
	OS.add_logger(c)
	var out: Image = PreviewScript._cpu_image(at)
	OS.remove_logger(c)
	assert(c.errors.is_empty(), "dışa aktarılmış oyunda kaynak png yok: hata basılmadan dokudan okunmalı: %s" % str(c.errors))
	assert(out == null or out.get_width() == 4)
