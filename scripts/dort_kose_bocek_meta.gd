extends RefCounted

## ADA (Dört Köşe) kelebek + ateş böceği alanları - tools/ates_bocegi/gen_ada_bocek.py --write ÜRETİR (elle düzenleme; üreteç ezer).
## Koordinatlar HARİTA KÖKÜNÜN yerel koordinatı (madde 1122).

## [merkez, yarıçap] - su kıyısı, ağaç / çalı kenarı, çiçek kümeleri; gece (ates_bocegi_fx.gd)
const FIREFLY_ZONES := [
	[Vector2(1083.4, 363.5), 62.4],
	[Vector2(1413.0, 374.3), 60.9],
	[Vector2(1619.2, 406.5), 60.4],
	[Vector2(823.5, 440.4), 61.8],
	[Vector2(599.4, 551.0), 72.7],
	[Vector2(1816.4, 581.1), 77.3],
	[Vector2(1367.8, 631.6), 69.0],
	[Vector2(988.4, 725.4), 59.3],
	[Vector2(1676.2, 773.2), 71.2],
	[Vector2(1484.2, 871.1), 74.3],
	[Vector2(1109.4, 902.1), 53.1],
	[Vector2(695.0, 931.9), 74.3],
	[Vector2(1273.8, 1017.2), 68.4],
	[Vector2(971.5, 1060.2), 66.5],
]

## [merkez, gezinme yarıçapı, konma noktaları (çiçek; boşsa konmaz), kelebek sayısı] - gündüz (kelebek_fx.gd)
const BUTTERFLY_SPOTS := [
	[Vector2(986.3, 449.1), 27.0, [Vector2(1060.8, 452.4), Vector2(935.7, 455.8), Vector2(933.8, 423.3), Vector2(1030.4, 468.4)], 1],
	[Vector2(1464.0, 472.0), 27.6, [Vector2(1462.3, 468.1)], 1],
	[Vector2(1280.0, 504.0), 24.4, [Vector2(1289.4, 517.2), Vector2(1269.8, 503.8), Vector2(1288.3, 500.6), Vector2(1269.8, 487.6)], 1],
	[Vector2(760.0, 568.0), 39.6, [], 1],
	[Vector2(1752.0, 568.0), 32.5, [], 1],
	[Vector2(956.0, 640.0), 29.9, [Vector2(954.9, 664.8), Vector2(953.3, 613.1), Vector2(954.4, 633.1), Vector2(966.2, 644.6)], 2],
	[Vector2(1640.0, 736.0), 29.3, [Vector2(1639.2, 743.2), Vector2(1639.4, 725.4)], 1],
	[Vector2(1298.7, 754.7), 25.8, [Vector2(1271.1, 775.8), Vector2(1319.0, 740.5), Vector2(1302.3, 744.8)], 2],
	[Vector2(680.0, 824.0), 23.1, [Vector2(678.9, 825.2)], 1],
	[Vector2(1480.0, 860.0), 24.5, [Vector2(1480.5, 855.5), Vector2(1494.8, 852.8), Vector2(1465.5, 857.2), Vector2(1482.2, 869.9)], 2],
	[Vector2(888.0, 872.0), 40.6, [], 1],
	[Vector2(1112.0, 904.0), 30.1, [Vector2(1112.5, 903.7)], 1],
	[Vector2(1272.0, 1000.0), 27.1, [Vector2(1270.2, 1000.8)], 1],
	[Vector2(1144.0, 1048.0), 23.8, [Vector2(1140.9, 1048.1)], 1],
]
