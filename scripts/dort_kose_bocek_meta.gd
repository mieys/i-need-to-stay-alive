extends RefCounted

## ADA (Dört Köşe) kelebek + ateş böceği alanları - tools/ates_bocegi/gen_ada_bocek.py --write ÜRETİR (elle düzenleme; üreteç ezer).
## Koordinatlar HARİTA KÖKÜNÜN yerel koordinatı (madde 1122).

## [merkez, yarıçap] - su kıyısı, ağaç / çalı kenarı, çiçek kümeleri; gece (ates_bocegi_fx.gd)
const FIREFLY_ZONES := [
	[Vector2(1204.1, 340.5), 67.1],
	[Vector2(1607.3, 411.5), 64.6],
	[Vector2(939.2, 427.4), 69.7],
	[Vector2(1814.7, 456.0), 69.9],
	[Vector2(729.4, 484.3), 64.3],
	[Vector2(1012.1, 648.6), 68.4],
	[Vector2(1779.3, 668.4), 69.5],
	[Vector2(547.5, 711.2), 70.8],
	[Vector2(793.2, 741.3), 66.3],
	[Vector2(1301.6, 804.6), 56.9],
	[Vector2(1573.1, 838.7), 61.4],
	[Vector2(1109.2, 903.0), 54.2],
	[Vector2(793.6, 965.9), 62.3],
	[Vector2(1222.6, 1033.9), 64.4],
	[Vector2(1003.0, 1078.6), 77.3],
]

## [merkez, gezinme yarıçapı, konma noktaları (çiçek; boşsa konmaz), kelebek sayısı] - gündüz (kelebek_fx.gd)
const BUTTERFLY_SPOTS := [
	[Vector2(1288.0, 424.0), 24.6, [Vector2(1285.9, 422.6)], 1],
	[Vector2(986.3, 449.1), 22.2, [Vector2(937.2, 424.8), Vector2(1064.5, 455.7), Vector2(985.1, 424.0), Vector2(1001.5, 454.8)], 2],
	[Vector2(1464.0, 472.0), 22.4, [Vector2(1462.5, 469.2)], 1],
	[Vector2(1656.0, 472.0), 33.0, [], 1],
	[Vector2(744.0, 568.0), 38.5, [], 1],
	[Vector2(1176.0, 584.0), 31.6, [], 1],
	[Vector2(956.0, 640.0), 22.7, [Vector2(951.1, 615.2), Vector2(953.7, 660.2), Vector2(949.4, 630.5), Vector2(967.2, 648.1)], 1],
	[Vector2(1696.0, 712.0), 31.7, [Vector2(1702.4, 713.1), Vector2(1685.0, 709.9)], 1],
	[Vector2(1288.0, 750.4), 30.2, [Vector2(1290.0, 729.1), Vector2(1253.0, 759.1), Vector2(1321.8, 740.5), Vector2(1300.8, 740.4)], 2],
	[Vector2(680.0, 824.0), 29.0, [Vector2(677.0, 820.8)], 1],
	[Vector2(1192.0, 824.0), 28.0, [Vector2(1191.4, 825.2)], 1],
	[Vector2(920.0, 840.0), 34.5, [], 1],
	[Vector2(1480.0, 860.0), 26.0, [Vector2(1481.5, 868.8), Vector2(1480.5, 855.5), Vector2(1462.8, 852.8), Vector2(1497.5, 857.2)], 1],
	[Vector2(1112.0, 904.0), 30.4, [Vector2(1114.9, 904.8)], 1],
	[Vector2(1144.0, 1048.0), 28.8, [Vector2(1144.4, 1048.2)], 1],
]
