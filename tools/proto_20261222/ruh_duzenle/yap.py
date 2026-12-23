import base64, json, os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
v = json.load(open("veri.json", encoding="utf8"))
CUMLE = {"speed": "Hareket hızın %s artar.", "heal_power": "Sağladığın tüm can ve kalkan %s artar.", "range": "Silahlarının menzili %s artar.",
 "regen": "Can yenilenmen %s artar.", "lifesteal": "Can çalman %s artar.", "dodge": "Sıvışma şansın %s artar.", "health": "Canın %s artar.",
 "shield_regen": "Kalkan yenilenmen %s artar.", "skill_cost": "Yeteneklerin %s daha az kalkan harcar.", "shield_protection": "Kalkanın hasarın %s daha fazlasını emer.",
 "crit_damage": "Kritik hasarın %s artar.", "shield_pen": "Yaratıkların kalkanını %s delersin.", "discount": "Dükkan fiyatları %s azalır."}
OZEL = {"t4b": "Kazandığın tecrübe %20 artar.",
 "t6a": "Her level kartında 2 kez bedava karıştırırsın, şansın 6 artar ancak ücretli karıştırma 2 kat pahalı olur.",
 "t6b": "Oyundan kazandığın Ruh Kıymığı ve Ustalık Puanı %30 artar ancak hasarın %10 azalır."}
for k, c in v["cards"].items():
    if k in OZEL: c["desc"] = OZEL[k]
    elif not c["desc"]: c["desc"] = CUMLE[c["stat"]] % c["val"].lstrip("+")
    c.pop("stat"); c.pop("val")
P = "../../../../Genel iconlar/"
RAVEN = P + "Free - Raven Fantasy Icons/Separated Files/16x16/fa%d.png"
COZY = P + "Cozy_Status_Icons/png_1x/"
def b64(yol):
    return base64.b64encode(open(yol, "rb").read()).decode()
v["oyun"] = list(v["icons"])
def raven(*ar):
    out = []
    for a, b in ar:
        for n in range(a, b + 1):
            v["icons"]["fa%d" % n] = b64(RAVEN % n)
            out.append("fa%d" % n)
    return out
cozy = []
for f in sorted(os.listdir(COZY)):
    k = "cozy_" + f[:-4]; v["icons"][k] = b64(COZY + f); cozy.append(k)
v["gruplar"] = [["Güçler", raven((593, 736), (849, 896))], ["Durumlar", cozy + raven((1073, 1120))], ["Büyü", raven((737, 848), (961, 1072))],
    ["Savaş", raven((1121, 1376))], ["Silah", raven((1441, 1824))], ["Zırh ve takı", raven((1825, 2192))],
    ["Eşya", raven((1, 256), (289, 416), (897, 960))], ["Yiyecek ve iksir", raven((257, 288), (417, 592))]]
ONERI = {
 "s1": [657, 663, 671, 735, 721, 1098, 593, "strengthened"], "c1": [659, 661, 1042, 603, 710, 595, "regen"],
 "k1": [598, 664, 1043, 855, 1101, 606, "shielded"], "t1": [118, 117, 116, 158, 1155, 119],
 "t2a": [668, 608, 12, 600, "lucky"], "t2c": [662, 12, 660, 1085, "studious", "inspired"],
 "c3": [1073, 670, 603, 1041, 1096, 659, "regen", "blessed"], "c4a": [1099, 607, 1124, 1118, 860, 665, "shielded"],
 "c4b": [742, 1093, 799, 1064, 734, 748, "bleeding"], "s2a": [724, 725, 732, 1133, 721, 1136, "hasted"],
 "s2b": [672, 728, 736, 1132, 1131, 1135, "focused"], "k2b": [669, 1077, 1130, 1155, 1087, 1025, "hasted"],
 "k3": [854, 858, 1152, 767, 1047, 1082, 1086, "armor_broken"], "k4a": [665, 1043, 857, 1088, 605, 1074, "rested"],
 "k4b": [1101, 853, 858, 1128, 1126, 721, "reflect"], "t2b": [160, 124, 157, 131, 130, 1163, "wealthy"],
 "t3": [1077, 1133, 1130, 13, 1164, "confused", "lucky"], "t5": [1156, 1084, 661, 711, 1090, 1097, 669, "charmed", "inspired"],
 "s5": [1105, 154, 723, 1137, 1135, 1148, "armor_broken"], "k2c": [596, 604, 598, 711, 1024, 1092, "mana_surge"],
 "b3s": [1100, 1125, 1134, 1136, 1154, "focused"], "b2n": [857, 1043, 1041, 1073, 603, 1149, "cleansed", "regen"],
 "b3n": [672, 731, 736, 1038, 721, 728, "strengthened"], "b2s": [670, 1042, 1041, 1091, 1073, 604, "blessed"],
 "k6a": [856, 858, 1082, 1084, 1089, 1101, "shielded"], "k6b": [742, 1093, 744, 794, 660, 677, "cursed", "bleeding"],
 "c6a": [1124, 1106, 664, 860, 1108], "s6a": [768, 740, 1048, 1039, 1152, 722, 730, "warm"],
 "c6b": [657, 1077, 658, 593, 659, 1140, "strengthened", "well_fed"], "s6b": [1080, 730, 663, 758, 744, 911, 1160, "burning"],
}
YENI = [
 ("n1", "Kan Öfkesi", "Eksik canının her %10'u hasarını %4 artırır ancak kalkanın %25 azalır.", [1093, 742, 744, 758, 748, 864, 734]),
 ("n2", "Kalabalık Avcısı", "Yakınındaki her 5 yaratık hasarını %4 artırır, en fazla %32 artar ancak canın %10 azalır.", [721, 1145, 1136, 673, 729, 1160, 862]),
 ("n3", "Kırık Kalkan", "Kalkanın boşken hasarın %25 artar ancak kalkanın %20 daha yavaş yenilenir.", ["armor_broken", 1105, 1107, 1137, 1128]),
 ("n4", "Ruh Hasatçısı", "Her 40 öldürmede canın 2 artar, en fazla 100 artar ancak oyuna %15 az canla başlarsın.", [862, 1165, 1053, 661, 863]),
 ("n5", "Dikenli Beden", "Sana vuran yaratık, verdiği hasarın 3 katını geri alır ancak silah hızın %10 azalır.", ["thorns", "reflect", 1112, 1068, 599]),
 ("n7", "Büyük Avcı", "Boss ve elitlere %30 fazla hasar verirsin ancak diğer yaratıklara %8 az hasar verirsin.", [1160, 864, 1135, 768, "focused"]),
 ("n8", "Ulti Ustası", "Ultinin bekleme süresi %25 azalır ancak diğer yeteneklerininki %10 uzar.", [1085, 12, 1047, 1083, "inspired"]),
 ("n9", "Rüzgar Adımı", "Hareket ederken hasarın %15 artar ancak dururken %15 azalır.", [667, 658, 1157, 725, "hasted"]),
 ("n10", "Kana Doymaz", "Can çalman ve yenilenmen %50 artar ancak canın %15 azalır.", [742, 799, 1064, 1073, "bleeding"]),
]
kartlar = {}
for i, ad, ac, l in YENI:
    ONERI[i] = l
    kartlar[i] = {"icon": ("fa%d" % l[0]) if isinstance(l[0], int) else "cozy_" + l[0], "name": ad, "desc": ac}
kartlar.update(v["cards"]); v["cards"] = kartlar
v["oneri"] = {k: [("fa%d" % x) if isinstance(x, int) else "cozy_" + x for x in l] for k, l in ONERI.items()}
for l in v["oneri"].values():
    for x in l:
        if x not in v["icons"]:
            v["icons"][x] = b64(RAVEN % int(x[2:]))
TEKLIF = {}
v["teklif"] = TEKLIF
font = base64.b64encode(open("../../../assets/fonts/m5x7.ttf", "rb").read()).decode()
h = open("sablon.html", encoding="utf8").read().replace("__FONT__", font).replace("__VERI__", json.dumps(v, ensure_ascii=False).replace("</", "<\\/"))
open("ruh_yolu_duzenle.html", "w", encoding="utf8", newline="\n").write(h)
print(len(h), len(v["cards"]))
