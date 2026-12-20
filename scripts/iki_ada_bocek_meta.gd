extends RefCounted

## ADA (Dört Köşe) kelebek + ateş böceği alanları - tools/ates_bocegi/gen_ada_bocek.py --write ÜRETİR (elle düzenleme; üreteç ezer).
## Koordinatlar HARİTA KÖKÜNÜN yerel koordinatı (madde 1122).

## [merkez, yarıçap] - su kıyısı, ağaç / çalı kenarı, çiçek kümeleri; gece (ates_bocegi_fx.gd)
const FIREFLY_ZONES := [
	[Vector2(1052.3, 869.2), 61.1],
	[Vector2(725.7, 995.7), 79.7],
	[Vector2(1243.4, 995.8), 72.9],
	[Vector2(611.7, 1303.5), 61.5],
	[Vector2(1235.7, 1336.7), 73.3],
	[Vector2(747.4, 1514.1), 68.1],
	[Vector2(1163.6, 1541.3), 73.8],
	[Vector2(970.3, 1635.5), 64.4],
]

## [merkez, gezinme yarıçapı, konma noktaları (çiçek; boşsa konmaz), kelebek sayısı] - gündüz (kelebek_fx.gd)
const BUTTERFLY_SPOTS := [
	[Vector2(1224.0, 968.0), 32.9, [Vector2(1221.1, 964.7)], 1],
	[Vector2(920.0, 984.0), 35.2, [], 1],
	[Vector2(1096.0, 1064.0), 29.9, [Vector2(1096.8, 1064.7)], 1],
	[Vector2(728.0, 1080.0), 24.5, [Vector2(726.9, 1078.5)], 1],
	[Vector2(1112.0, 1288.0), 22.4, [Vector2(1110.5, 1285.2)], 1],
	[Vector2(1234.7, 1346.7), 22.7, [Vector2(1241.7, 1348.2), Vector2(1253.4, 1334.5), Vector2(1207.2, 1352.1)], 1],
	[Vector2(792.0, 1384.0), 35.2, [], 1],
	[Vector2(1165.3, 1469.3), 31.3, [Vector2(1174.4, 1447.2), Vector2(1175.6, 1478.9), Vector2(1145.9, 1481.0)], 1],
	[Vector2(968.0, 1512.0), 39.0, [], 1],
]
