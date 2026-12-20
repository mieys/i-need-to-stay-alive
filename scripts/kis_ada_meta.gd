extends RefCounted

## AYAZ ZİRVESİ (kis_ada) haritasının çalışma anı verisi - tools/kis_ada/gen_kis_ada.py --write ÜRETİR (elle düzenleme; üreteç ezer).
## Koordinatlar dünya pikseli (Harita (0,0)'da). Oyun alanı = çitli düz kar açıklığı + sisli çam ormanı şeridi.

const PLAY_CELLS := Rect2i(32, 20, 114, 77)
const SPAWN := Vector2(1432, 1032)
## Yaratık doğuşu (Sis ormanı = çit + çit dışı orman): yürünür alandan (en az, en çok) hücre geride; üreteçteki aday sayısı 1022
const SIS_DOGUS_GERI := Vector2i(3, 7)
## Gece ışıkları: [tür, dünya konumu] - kis_fx.gd kurar (profil "meta")
const LIGHTS := [
	["kamp_atesi", Vector2(1960.0, 709.0)],
	["kamp_atesi", Vector2(840.0, 837.0)],
	["kamp_atesi", Vector2(1256.0, 581.0)],
]
## ISINMA NOKTALARI: [tür, dünya konumu (ateşin dibi), yarıçap px] - kis_fx.gd "isi_kaynagi" grubuna koyar, kis_soguk.gd okur.
const HEAT_SOURCES := [
	["kamp_atesi", Vector2(1960.0, 713.6), 120.0],
	["kamp_atesi", Vector2(840.0, 841.6), 120.0],
	["kamp_atesi", Vector2(1256.0, 585.6), 120.0],
]
## Duman tüten ateşler: alevin tepesi (dünya px)
const SMOKE := [
	Vector2(1960.0, 693.0),
	Vector2(840.0, 821.0),
	Vector2(1256.0, 565.0),
]
## Sıcak kaynak yok
const STEAM := []
## Uçurum dibindeki bulutlar (scripts/gok_arka.gd): [kaynak dikdörtgen (assets/map/kis_ada_bulut.png), dünya px sol üst]
const ETEK_BULUT := [
]
