extends RefCounted

## ADA (Dört Köşe) kelebek + ateş böceği alanları - tools/ates_bocegi/gen_ada_bocek.py --write ÜRETİR (elle düzenleme; üreteç ezer).
## Koordinatlar HARİTA KÖKÜNÜN yerel koordinatı (madde 1122).

## [merkez, yarıçap] - su kıyısı, ağaç / çalı kenarı, çiçek kümeleri; gece (ates_bocegi_fx.gd)
const FIREFLY_ZONES := [
	[Vector2(1477.0, 553.7), 56.3],
	[Vector2(2643.6, 636.7), 54.9],
	[Vector2(1720.7, 644.2), 64.3],
	[Vector2(2230.3, 771.4), 63.3],
	[Vector2(1911.8, 822.0), 66.1],
	[Vector2(1467.0, 869.8), 59.0],
	[Vector2(2441.2, 1002.5), 62.2],
	[Vector2(2618.8, 1288.6), 55.5],
	[Vector2(1625.6, 1291.8), 60.4],
	[Vector2(643.5, 1356.2), 57.8],
	[Vector2(2149.1, 1386.7), 57.3],
	[Vector2(1099.0, 1414.2), 59.9],
	[Vector2(1495.5, 1435.1), 57.0],
]

## [merkez, gezinme yarıçapı, konma noktaları (çiçek; boşsa konmaz), kelebek sayısı] - gündüz (kelebek_fx.gd)
const BUTTERFLY_SPOTS := [
	[Vector2(2120.0, 408.0), 41.8, [], 1],
	[Vector2(2498.7, 408.0), 23.2, [Vector2(2504.1, 404.8), Vector2(2472.4, 408.2), Vector2(2520.4, 404.8)], 2],
	[Vector2(2680.0, 456.0), 29.6, [Vector2(2679.9, 457.4)], 1],
	[Vector2(1480.0, 552.0), 28.9, [Vector2(1481.2, 552.8)], 1],
	[Vector2(2672.0, 584.0), 28.8, [Vector2(2678.3, 580.1), Vector2(2663.8, 584.3)], 1],
	[Vector2(2280.0, 648.0), 33.5, [], 1],
	[Vector2(1040.0, 808.0), 30.3, [Vector2(1033.2, 791.4), Vector2(1051.1, 822.5)], 1],
	[Vector2(1512.0, 808.0), 33.1, [Vector2(1511.4, 806.7)], 1],
	[Vector2(2360.0, 824.0), 35.2, [], 1],
	[Vector2(712.0, 888.0), 29.0, [Vector2(695.9, 888.9), Vector2(725.4, 887.5)], 1],
	[Vector2(1400.0, 920.0), 25.8, [Vector2(1400.5, 919.5)], 1],
	[Vector2(2061.3, 1010.7), 27.2, [Vector2(2058.1, 998.4), Vector2(2058.1, 1031.1), Vector2(2068.8, 1000.2)], 1],
	[Vector2(2360.0, 1048.0), 36.3, [], 1],
	[Vector2(1864.0, 1064.0), 33.5, [], 1],
	[Vector2(1384.0, 1272.0), 32.1, [], 1],
	[Vector2(2616.0, 1288.0), 24.6, [Vector2(2615.4, 1288.0)], 1],
	[Vector2(1970.7, 1304.0), 33.2, [Vector2(1962.7, 1287.1), Vector2(1973.8, 1318.0), Vector2(1977.3, 1305.3)], 2],
	[Vector2(642.7, 1352.0), 24.5, [Vector2(629.5, 1348.9), Vector2(648.9, 1337.1), Vector2(646.1, 1369.4)], 2],
	[Vector2(2160.0, 1352.0), 24.4, [Vector2(2167.8, 1337.3), Vector2(2154.3, 1367.9)], 1],
	[Vector2(2504.0, 1352.0), 29.7, [Vector2(2503.5, 1348.7)], 1],
	[Vector2(824.0, 1368.0), 23.3, [Vector2(826.8, 1353.3), Vector2(821.2, 1385.3)], 1],
	[Vector2(1096.0, 1408.0), 29.5, [Vector2(1078.9, 1414.5), Vector2(1110.1, 1400.4)], 1],
	[Vector2(2360.0, 1424.0), 30.1, [Vector2(2360.9, 1416.3), Vector2(2362.8, 1429.1)], 1],
	[Vector2(1496.0, 1432.0), 23.3, [Vector2(1498.7, 1429.2)], 1],
	[Vector2(2034.7, 1432.0), 30.8, [Vector2(2023.1, 1447.2), Vector2(2041.7, 1412.2), Vector2(2037.4, 1430.5)], 2],
	[Vector2(1896.0, 1480.0), 30.1, [Vector2(1896.8, 1481.4)], 1],
]
