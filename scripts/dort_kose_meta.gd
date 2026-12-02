extends RefCounted

## DÖRT KÖŞE haritasının çalışma anı verisi - tools/dort_kose/gen_dort_kose.py --write ÜRETİR (elle düzenleme; üreteç ezer).
## Koordinatlar dünya pikseli (Harita (0,0)'da). Oyun alanı = adanın sınır kutusu (içindeki deniz su collision'ıyla yürünmez).

const PLAY_CELLS := Rect2i(22, 10, 107, 69)
const SPAWN := Vector2(1160, 776)
