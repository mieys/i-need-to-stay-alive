extends Node

## GÖK IŞIĞI (madde 764): sun_clouds.gd'nin light_layer'ındaki "GokIsigi" (shaders/gok_isigi.gdshader, prototip G2 "Canlı").
## Doğrulananlar: ışık açık + Ayarlar'daki "Güneş Işığı / Bulut Gölgesi" satırı görünür (any_enabled), doğru katmanda ve shader'da;
## açık havada görünür, grafik ayarı kapalıyken ve ev içinde ANINDA hiç çizilmez, dışarı çıkınca geri gelir.

const SunCloudsScript: GDScript = preload("res://scripts/sun_clouds.gd")
const SkyShader: Shader = preload("res://shaders/gok_isigi.gdshader")
const PerdeShader: Shader = preload("res://shaders/gunes_perde.gdshader")


class FakePlayer extends Node2D:
	var indoors := false

	func is_indoors_now() -> bool:
		return indoors

	func is_underground_now() -> bool:
		return false


func _make() -> CanvasLayer:
	var sc: CanvasLayer = SunCloudsScript.new()
	add_child(sc)
	add_child(sc.light_layer)
	return sc


func _free(sc: CanvasLayer) -> void:
	sc.light_layer.queue_free()
	sc.queue_free()
	await get_tree().process_frame


func test_sky_light_is_enabled_and_on_the_light_layer() -> void:
	assert(SunCloudsScript.SKY_LIGHT_ENABLED, "gök ışığı açık olmalı")
	assert(SunCloudsScript.any_enabled(), "gök ışığı açıkken Ayarlar > Grafik 'Güneş Işığı / Bulut Gölgesi' satırı görünmeli")
	var sc := _make()
	var rect := sc.light_layer.get_node_or_null("GokIsigi") as ColorRect
	assert(rect != null, "GokIsigi light_layer'da (sisin arkası, HUD'dan önce) olmalı")
	var want: Shader = PerdeShader if SunCloudsScript.SKY_LIGHT_PERDE else SkyShader
	assert((rect.material as ShaderMaterial).shader == want, "GokIsigi seçili ışık shader'ını kullanmalı (perde / gök ışığı)")
	assert(rect.mouse_filter == Control.MOUSE_FILTER_IGNORE, "tıklamaları yutmamalı")
	await _free(sc)


func test_graphics_toggle_and_indoors_hide_it_instantly() -> void:
	var was: bool = UISound.gfx_sun_clouds
	var player := FakePlayer.new()
	player.add_to_group("player")
	add_child(player)
	var sc := _make()
	var rect := sc.light_layer.get_node("GokIsigi") as ColorRect
	UISound.gfx_sun_clouds = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert(rect.visible, "açık havada, ayar açıkken görünmeli")
	UISound.gfx_sun_clouds = false
	await get_tree().process_frame
	assert(not rect.visible, "grafik ayarı kapalıyken (Düşük/Orta) hiç çizilmemeli")
	UISound.gfx_sun_clouds = true
	player.indoors = true
	await get_tree().process_frame
	assert(not rect.visible, "ev içine girince anında kapanmalı")
	player.indoors = false
	await get_tree().process_frame
	await get_tree().process_frame
	assert(rect.visible, "dışarı çıkınca geri gelmeli")
	UISound.gfx_sun_clouds = was
	player.queue_free()
	await _free(sc)
