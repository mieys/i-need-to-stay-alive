import json
import re
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
SITE = HERE / "site_doku"
(SITE / "img").mkdir(parents=True, exist_ok=True)
MAP = [("orijinal", "eski"), ("tam", "tam"), ("koyu", "koyu"), ("yari", "yari")]
for scr in ["secim", "seviye", "pazar"]:
    for key, src in MAP:
        im = Image.open(HERE / "out_doku" / f"{scr}_{src}.png").convert("RGB")
        im.save(SITE / "img" / f"{scr}_{key}.webp", quality=92, method=6)
        im.resize((480, 270), Image.LANCZOS).save(SITE / "img" / f"{scr}_{key}_k.webp", quality=85, method=6)
V = [
    ["orijinal", "Şu anki (ince damar)", ["#271a11", "#4b3320", "#86623f"]],
    ["tam", "Tahta", ["#302521", "#523c27", "#634b2b"]],
    ["koyu", "Koyu tahta", ["#20150f", "#38271a", "#45321d"]],
    ["yari", "Yarı saydam tahta", ["#2b1d14", "#3d2a1b", "#574029"]],
]
s = (HERE / "site" / "index.html").read_text(encoding="utf8")


def rep(old, new):
    global s
    assert s.count(old) == 1, old[:60]
    s = s.replace(old, new)


rep("<title>Arayüz renk denemesi</title>", "<title>Tahta doku denemesi</title>")
s = re.sub(r'<meta name="claude:search" content="[^"]*">', '<meta name="claude:search" content="Oyunun pencere zeminine kullanıcının verdiği ahşap tahta dokusu konmuş hâlleri: şu anki ince damar, tahta, koyu tahta ve yarı saydam tahta; üç gerçek oyun ekranında, basılı tutunca şu anki hâlle kıyaslanır.">', s, count=1)
rep("<h1>Kahverengi arayüz başka renkte nasıl durur?</h1>", "<h1>Tahta doku pencerelerde nasıl duruyor?</h1>")
s = re.sub(r'<p class="lede">.*?</p>', '<p class="lede">Gönderdiğin tahta dokusu oyunun kendisinde pencere zeminine kondu ve ekranlar yeniden yakalandı (önizleme boyaması değil). Yalnız zemin dokusu değişiyor; çerçeveler, düğmeler, yazılar ve ikonlar aynı. İç kartlar eskisi gibi dokuyu %35 gösteriyor, gömme kutular dokunun koyu hâlini alıyor.</p>', s, count=1, flags=re.S)
rep("Basılı tut: şu anki kahve", "Basılı tut: şu anki")
rep("13 hâli", "4 hâli")
s = re.sub(r'<p class="note">.*?</p>', '<p class="note">Doku: verdiğin görselden çıkarılan 48×48 piksellik karo, 4 renk (#302521, #3b2e28, #523c27, #634b2b), oyunun ızgarasına uygun 3× büyütülmüş. İki görselin ikisi de aynı karo (biri döşenmiş hâli). Koyu tahta aynı karonun açıklığı %72\'ye indirilmiş hâli; yarı saydam tahta dokuyu %50 gösterip altındaki şu anki zemin rengini karıştırıyor. 1:1 düğmesiyle piksel piksel bakabilirsin.</p>', s, count=1, flags=re.S)
s = re.sub(r"const V=\[.*?\];", "const V=" + json.dumps(V, ensure_ascii=False) + ";", s, count=1, flags=re.S)
rep('let st={s:"secim",v:"yosun"};', 'let st={s:"secim",v:"koyu"};')
s = s.replace('localStorage.getItem("renk_tema")', 'localStorage.getItem("tahta_doku")').replace('localStorage.setItem("renk_tema"', 'localStorage.setItem("tahta_doku"')
(SITE / "index.html").write_text(s, encoding="utf8")
print("ok")
