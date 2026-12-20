extends SceneTree

## "Ev içi" (house interior) TMX'ini res://scenes/ev_ici_baked.tscn'e "bake"
## eder - bkz. tools/bake_harita.gd ile AYNI yöntem (YATI'nin TilemapCreator'ı
## elle çalıştırılıyor), çünkü bu tmx de proje içinde normal import akışına
## sokulmamış, kaynak Tiled dosyası olarak duruyor.

## Kullanıcı isteği: ev içi haritası artık "harita/ev içi.tmx" dosyasından güncelleniyor
## (eskiden "harita/Ev içi/ev denemesi.tmx"). Tileset'ler "Ev içi/" klasöründe kalıyor.
## 2026-10-19 (madde 302/310): COZY EV oyuna alındı - kaynak artık "harita/cozy_ev.tmx" (üreticisi
## tools/proto_20261019/cozy_ev/gen_cozy_ev.py; Tiled'da da düzenlenebilir). Eski "ev içi.tmx" dosyası duruyor, bake edilmiyor.
const TMX_PATH := "res://harita/cozy_ev.tmx"
## 2026-11-19 (madde 790): B YERLEŞİMİ (sol yatak odası dış sol duvarda, mutfak salona açık) AYRI dosyalarda:
## "-- b" argümanıyla harita/cozy_ev_b.tmx -> scenes/ev_ici_baked_b.tscn. Oyunda hangisi: house_interior.gd EV_YERLESIMI_B.
##   Godot --headless --path . -s res://tools/bake_ev_ici.gd [-- b]
const TMX_PATH_B := "res://harita/cozy_ev_b.tmx"
const OUT_PATH := "res://scenes/ev_ici_baked.tscn"
const OUT_PATH_B := "res://scenes/ev_ici_baked_b.tscn"
## 2026-12-02: C YERLEŞİMİ (küçük, basamaklı; "-- c") harita/cozy_ev_c.tmx -> scenes/ev_ici_baked_c.tscn.
const TMX_PATH_C := "res://harita/cozy_ev_c.tmx"
const OUT_PATH_C := "res://scenes/ev_ici_baked_c.tscn"
## 2026-12-05 (madde 971): D = Dört Köşe adasının hamam-paketi evi ("-- d"): harita/hamam_ev_ici.tmx -> scenes/ev_ici_baked_d.tscn.
const TMX_PATH_D := "res://harita/hamam_ev_ici.tmx"
const OUT_PATH_D := "res://scenes/ev_ici_baked_d.tscn"
## 2026-12-05: E = Çöl Yarımadasının cam ustası paketi evi ("-- e"): harita/col_ev_ici.tmx (tools/col_ev/gen_col_ev.py) -> scenes/ev_ici_baked_e.tscn.
const TMX_PATH_E := "res://harita/col_ev_ici.tmx"
const OUT_PATH_E := "res://scenes/ev_ici_baked_e.tscn"
## 2026-12-06: F = Ayaz Zirvesi'nin avcı kulübesi ("-- f"): harita/avci_ev_ici.tmx (tools/avci_ev/gen_avci_ev.py) -> scenes/ev_ici_baked_f.tscn.
const TMX_PATH_F := "res://harita/avci_ev_ici.tmx"
const OUT_PATH_F := "res://scenes/ev_ici_baked_f.tscn"
const TMX_PATH_G := "res://harita/kale_ev_ici.tmx"
const OUT_PATH_G := "res://scenes/ev_ici_baked_g.tscn"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var tmx: String = TMX_PATH_G if args.has("g") else TMX_PATH_F if args.has("f") else TMX_PATH_E if args.has("e") else TMX_PATH_D if args.has("d") else TMX_PATH_C if args.has("c") else (TMX_PATH_B if args.has("b") else TMX_PATH)
	var out: String = OUT_PATH_G if args.has("g") else OUT_PATH_F if args.has("f") else OUT_PATH_E if args.has("e") else OUT_PATH_D if args.has("d") else OUT_PATH_C if args.has("c") else (OUT_PATH_B if args.has("b") else OUT_PATH)
	var creator_script: GDScript = preload("res://addons/YATI/TilemapCreator.gd")
	var creator: RefCounted = creator_script.new()
	var map_node: Node = creator.create(tmx) as Node
	if map_node == null:
		printerr("Ev içi bake başarısız: TilemapCreator boş node döndürdü.")
		quit(1)
		return
	var packed_scene: PackedScene = PackedScene.new()
	var pack_result: Error = packed_scene.pack(map_node)
	map_node.free()
	if pack_result != OK:
		printerr("Ev içi bake başarısız: PackedScene.pack sonucu %s" % pack_result)
		quit(1)
		return
	var save_result: Error = ResourceSaver.save(packed_scene, out)
	if save_result != OK:
		printerr("Ev içi bake başarısız: ResourceSaver sonucu %s" % save_result)
		quit(1)
		return
	print("Ev içi bake tamamlandı: %s" % out)
	quit(0)
