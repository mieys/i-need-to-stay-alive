import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
src = (HERE / "site" / "index.html").read_text(encoding="utf8")
sw = json.loads((HERE / "site_kahve" / "renkler.json").read_text(encoding="utf8"))


def rep(old, new, s):
    assert s.count(old) == 1, old[:60]
    return s.replace(old, new)


s = src
s = rep("<title>Arayüz renk denemesi</title>", "<title>Kahve ton denemesi</title>", s)
s = re.sub(r'<meta name="claude:search" content="[^"]*">',
           '<meta name="claude:search" content="Oyunun kahverengi arayüz panellerinin ve çerçevelerinin yedi farklı kahve tonundaki hâllerini gerçek oyun ekranları üzerinde karşılaştıran sayfa. Boya kartelası gibi renk çiplerinden biri seçilir, büyük ekranda görülür, basılı tutunca şu anki kahveyle kıyaslanır; altta tüm tonlar yan yana durur.">', s, count=1)
s = rep("<h1>Kahverengi arayüz başka renkte nasıl durur?</h1>", "<h1>Hangi kahve daha iyi duruyor?</h1>", s)
s = re.sub(r'<p class="lede">Oyundan alınan üç gerçek ekranda.*?</p>',
           '<p class="lede">Arayüz yine kahve; yalnız tonu değişiyor. Üç gerçek ekranda panel, çerçeve ve ahşap düğmeler 7 farklı kahveye çekildi: daha sıcak, daha koyu, daha kızıl, daha açık, daha toprak ya da daha gri. Altın/krem yazılar, ikonlar, portreler ve dünya aynı.</p>', s, count=1, flags=re.S)
s = rep("Basılı tut: şu anki kahve", "Basılı tut: şu anki", s)
s = rep("Seçili ekranın 13 hâli.", "Seçili ekranın 8 hâli.", s)
s = re.sub(r'<p class="note">.*?</p>',
           '<p class="note">Nasıl yapıldı: aynı yakalanmış oyun ekranlarında kahverengi pikseller OkLCH renk uzayında hafifçe kaydırıldı (ton birkaç derece, doygunluk ve açıklık oranla). Rollerin birbirine göre farkı korunuyor, yani gölge ve ışık bantları aynı kalıyor. Bu bir önizleme: seçilen ton oyunda <code>hud_theme.gd</code> paletine ve ahşap dokulara aynı kaydırmayla uygulanır.</p>', s, count=1, flags=re.S)
s = re.sub(r"const V=\[.*?\];", "const V=" + json.dumps(sw, ensure_ascii=False) + ";", s, count=1, flags=re.S)
s = rep('let st={s:"secim",v:"yosun"};', 'let st={s:"secim",v:"ceviz"};', s)
s = s.replace('localStorage.getItem("renk_tema")', 'localStorage.getItem("kahve_ton")').replace('localStorage.setItem("renk_tema"', 'localStorage.setItem("kahve_ton"')
(HERE / "site_kahve" / "index.html").write_text(s, encoding="utf8")
print("ok", len(s))
