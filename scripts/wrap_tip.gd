extends RefCounted

## Satır kaydıran ipucu (tooltip) kutusu. Godot'un yerleşik ipucu uzun metni KAYDIRMAZ - tek satırda ekran dışına taşar
## (kullanıcı 2026-11-17: "yazılar sağa doğru sonsuzca gidiyor"). Denetimler `_make_custom_tooltip` içinde WrapTip.make çağırır
## (tip_hbox.gd / tip_button.gd / tip_center.gd). İlk satır başlık (vurgu rengi), kalanı gövde.

const DK := preload("res://scripts/menu_dark_kit.gd")
const MAX_W := 720.0


static func make(text: String, owner: Control, max_w: float = MAX_W) -> Control:
	var w: float = minf(max_w, maxf(240.0, owner.get_viewport_rect().size.x * 0.4))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	var parts: PackedStringArray = text.split("\n", false, 1)
	if parts.is_empty():
		return col
	var has_body: bool = parts.size() > 1
	if has_body:
		col.add_child(_label(parts[0], DK.C_ACCENT, w))
		col.add_child(_label(parts[1], DK.C_TEXT, w))
	else:
		col.add_child(_label(parts[0], DK.C_TEXT, w))
	return col


static func _label(t: String, c: Color, w: float) -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "TooltipLabel"
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l
