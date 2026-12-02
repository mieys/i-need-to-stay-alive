extends CenterContainer

## Satır kaydıran ipucu (bkz. wrap_tip.gd).
const WrapTip := preload("res://scripts/wrap_tip.gd")


func _make_custom_tooltip(for_text: String) -> Object:
	if for_text.is_empty():
		return null
	return WrapTip.make(for_text, self)
