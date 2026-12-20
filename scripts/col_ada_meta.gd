extends RefCounted

## ÇÖL YARIMADASI (col_ada) haritasının çalışma anı verisi - tools/col_ada/gen_col_ada.py --write ÜRETİR (elle düzenleme; üreteç ezer).
## Koordinatlar dünya pikseli (Harita (0,0)'da). Oyun alanı = burun kutusu + deniz payı (KARE; kuzeyi kapalı anakara).

const PLAY_CELLS := Rect2i(32, 20, 92, 92)
const SPAWN := Vector2(1240, 1192)
