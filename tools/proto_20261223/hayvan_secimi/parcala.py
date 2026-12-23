import base64, io, json, os, sys
from PIL import Image
SRC, DOG, OUT = sys.argv[1:4]
D, L, R, U = 0, 1, 2, 3
def clip(f, etiket, satir, cols=3, rows=4, c0=0, seq=(0, 1, 2, 1), path=None):
    im = Image.open(path or os.path.join(SRC, f + ".png")).convert("RGBA")
    fw, fh = im.width // cols, im.height // rows
    fr = [im.crop(((c0 + s) * fw, satir * fh, (c0 + s + 1) * fw, (satir + 1) * fh)) for s in seq]
    b = [x.getbbox() for x in fr]
    assert all(b), (f, satir)
    x0, y0, x1, y1 = min(q[0] for q in b), min(q[1] for q in b), max(q[2] for q in b), max(q[3] for q in b)
    w, h = x1 - x0, y1 - y0
    s = Image.new("RGBA", (w * len(fr), h))
    for i, x in enumerate(fr):
        s.paste(x.crop((x0, y0, x1, y1)), (i * w, 0))
    o = io.BytesIO(); s.save(o, "PNG")
    return dict(ad=etiket, w=w, h=h, n=len(fr), src="data:image/png;base64," + base64.b64encode(o.getvalue()).decode())
def yuru(f, **k):
    return [clip(f, "yandan", R, **k), clip(f, "önden", D, **k)]
def kus(k):
    return yuru(k + "_fly") + [clip(k + "_sit", "konmuş", R)]
def maymun(i):
    k = dict(cols=12, rows=8, c0=i * 3); f = "monkey_8sheet"
    return yuru(f, **k) + [clip(f, "sevinme", 4, **k), clip(f, "muz yeme", 6, **k)]
def sekiz(f, i):
    k = dict(cols=12, rows=8, c0=(i % 4) * 3); a = (i // 4) * 4
    return [clip(f, "yandan", a + R, **k), clip(f, "önden", a + D, **k)]
tek = lambda f: [["", yuru(f)]]
G = [
 ("kucuk", "Küçük ve yavru", "Boyları hazır, küçültmeden evcil olur.", [
  ("aslan_yavrusu", "Aslan yavrusu", tek("lion_cub")), ("kaplan_yavrusu", "Kaplan yavrusu", tek("tiger_cub")),
  ("panter_yavrusu", "Panter yavrusu", tek("panther_cub")), ("fil_yavrusu", "Fil yavrusu", tek("elephant_baby")),
  ("maymun", "Maymun", [[a, maymun(i)] for i, a in enumerate(["Kahverengi", "Mavi gri", "Gri", "Turuncu"])]),
  ("penguen", "Penguen", tek("penguin")), ("penguen_yavrusu", "Penguen yavrusu", tek("penguin_baby")),
  ("fok", "Fok", tek("seal")), ("mors", "Mors", tek("walrus")), ("kaplumbaga", "Kaplumbağa", tek("turtle")),
  ("kurbaga", "Kurbağa", tek("frog") and [["", yuru("frog")]]), ("kertenkele", "Kertenkele", tek("lizard")),
  ("yengec", "Yengeç", tek("crab")), ("at_nali_yengeci", "At nalı yengeci", tek("horseshoe_crab"))]),
 ("ucan", "Uçanlar", "Kuşların hem uçma hem konma kareleri var.", [
  ("ari", "Arı", tek("bee")), ("baykus", "Baykuş", [["", kus("owl")]]), ("papagan", "Papağan", [["", kus("parrot")]]),
  ("tukan", "Tukan", [["", kus("toucan")]]), ("akbaba", "Akbaba", [["", kus("vulture")]]),
  ("kelebek", "Kelebek", [[a, sekiz("bugs_8sheet", i)] for i, a in enumerate(["Sarı", "Mavi", "Pembe", "Gri mavi"])])]),
 ("buyuk", "Büyük hayvanlar", "Ayı gibi iri bir evcil olur ya da küçültülür.", [
  ("aslan", "Aslan", tek("lion")), ("disi_aslan", "Dişi aslan", tek("lioness")), ("kaplan", "Kaplan", tek("tiger")),
  ("panter", "Panter", tek("panther")), ("kilic_disli", "Kılıç dişli kaplan", tek("sabretooth")), ("goril", "Goril", tek("gorilla")),
  ("kanguru", "Kanguru", tek("kangaroo")), ("zebra", "Zebra", tek("zebra")), ("gergedan", "Gergedan", tek("rhinoceros")),
  ("su_aygiri", "Su aygırı", tek("hippo")), ("fil", "Fil", tek("elephant")), ("mamut", "Mamut", tek("mammoth")),
  ("bizon", "Bizon", tek("bison")), ("manda", "Manda", tek("buffalo")),
  ("deve", "Deve", [["Sade", yuru("camel_a")], ["Süslü", yuru("camel_a_pack")]]),
  ("cift_horguclu_deve", "Çift hörgüçlü deve", [["Sade", yuru("camel_b")], ["Yüklü", yuru("camel_b_pack")]]),
  ("timsah", "Timsah", tek("crocodile"))]),
 ("deniz", "Deniz hayvanları", "Karada ancak havada yüzer gibi süzülerek gezer.", [
  ("deniz_kaplumbagasi", "Deniz kaplumbağası", tek("seaturtle")),
  ("balon_baligi", "Balon balığı", [["Şişmiş", yuru("pufferfish_big")], ["Sönük", yuru("pufferfish_small")]]),
  ("vatoz", "Vatoz", tek("ray")), ("kilic_baligi", "Kılıç balığı", tek("swordfish")),
  ("kopekbaligi", "Köpekbalığı", [["Mavi", yuru("shark_full_blue_1")], ["Kahverengi", yuru("shark_full_brown_1")]]),
  ("kucuk_balik", "Küçük balık", [[a, sekiz("fish_8sheet", i)] for i, a in [(1, "Kırmızı"), (3, "Mavi"), (2, "Kahverengi"), (5, "Sarı"), (6, "Gri"), (7, "Yeşil")]])]),
]
dog = Image.open(DOG)
veri = dict(kopek=clip(None, "köpek", 6, cols=dog.width // 48, rows=dog.height // 48, seq=(0, 1, 2, 3), path=DOG),
  gruplar=[dict(id=a, ad=b, not_=c, h=[dict(id=x, ad=y, v=[dict(ad=q, k=k) for q, k in z]) for x, y, z in h]) for a, b, c, h in G])
json.dump(veri, open(OUT, "w", encoding="utf-8"), ensure_ascii=False)
print([(g["ad"], len(g["h"])) for g in veri["gruplar"]], sum(len(g["h"]) for g in veri["gruplar"]), veri["kopek"]["w"], veri["kopek"]["h"])
