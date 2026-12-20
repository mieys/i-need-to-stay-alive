# Bram (karakter 17) portre arka plani secenekleri - gen_portre_tema.py diliyle 28x28 sanat pikseli, onizleme blur + yuz ile.
#   python tools/proto_20261215/demirci/portre_bg.py   -> out/portre_bg.png
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "tools", "proto_20261108", "portre_tema"))
from PIL import Image, ImageDraw, ImageFont
import gen_portre_tema as G
import gen_portre_zoom as Zm
import gen_portre_odak as Od

N = G.N
EYE = 10.5


def anvil(im, x, y, col, hi):
    G.rect(im, x, y, 7, 2, col)
    G.rect(im, x - 2, y, 2, 1, col)
    G.rect(im, x + 2, y + 2, 3, 2, col)
    G.rect(im, x + 1, y + 4, 5, 1, col)
    G.rect(im, x, y, 7, 1, hi)


def forge_a():
    im = G.bands(["#2a2f38", "#323844", "#3c4250", "#5a3a2a", "#8a4a22"], [3, 3, 2, 1, 1])
    for (x, y, c) in [(3, 5, "#f0a040"), (5, 2, "#e07030"), (23, 4, "#f0a040"), (25, 8, "#e07030"), (21, 1, "#ffd080"), (2, 10, "#ffd080")]:
        G.px(im, [(x, y)], c)
    anvil(im, 20, 20, "#1c1f26", "#5a6070")
    return im


def forge_b():
    im = G.bands(["#4a5a6a", "#56687a", "#62768a", "#6e8296"], [3, 3, 3, 2])
    for (x, y) in [(4, 4), (23, 3)]:
        G.star(im, x, y, "#ffc070")
    for (x, y, c) in [(2, 9, "#f08a3a"), (6, 12, "#f08a3a"), (25, 10, "#f08a3a"), (21, 7, "#ffc070")]:
        G.px(im, [(x, y)], c)
    anvil(im, 2, 21, "#2c3440", "#8a9aac")
    return im


def forge_c():
    im = G.bands(["#1e1a1c", "#262022", "#2e2628", "#382c2a"], [3, 3, 3, 2])
    G.disc(im, 14, 13, 10.5, "#6a2a18")
    G.disc(im, 14, 13, 8.5, "#a8441e")
    G.disc(im, 14, 13, 6.0, "#e07a2c")
    G.rect(im, 0, 22, N, 6, "#2a2224")
    G.rect(im, 0, 22, N, 1, "#4a3a36")
    for (x, y) in [(4, 4), (24, 6), (6, 9)]:
        G.px(im, [(x, y)], "#ffb860")
    return im


VARIANTS = [("A", "Demirhane: is kurumlu tas + alttan kor + ors", forge_a),
            ("B", "Celik mavisi + ucusan kivilcimlar + ors", forge_b),
            ("C", "Ocak agzi: koyu duvar + arkada kizgin ocak", forge_c)]


def main():
    face = G.face(os.path.join(ROOT, "assets", "characters", "demirci_portrait.png"))
    font = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "m5x7.ttf"), 16)
    cw = 18 * 3 + 24 * 3 + 40
    sheet = Image.new("RGBA", (len(VARIANTS) * (cw + 20) + 20, 150), G.C("#17110c"))
    d = ImageDraw.Draw(sheet)
    for i, (k, desc, fn) in enumerate(VARIANTS):
        bg = Od.blur(fn(), 0.7)
        x0 = 20 + i * (cw + 20)
        d.text((x0, 6), "%s  %s" % (k, desc), font=font, fill=G.C("#f3e6cc"))
        p = bg.crop(Zm.bg_box(18)).copy()
        p.alpha_composite(face.crop(Zm.crop_box(EYE, 18, Zm.EYE_AT_PANEL)))
        sheet.alpha_composite(p.resize((54, 54), Image.NEAREST), (x0, 40))
        c = bg.crop(Zm.bg_box(24)).copy()
        c.alpha_composite(face)
        sheet.alpha_composite(c.resize((72, 72), Image.NEAREST), (x0 + 70, 40))
    os.makedirs(os.path.join(HERE, "out"), exist_ok=True)
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(os.path.join(HERE, "out", "portre_bg.png"))
    print(Zm.crop_box(EYE, 18, Zm.EYE_AT_PANEL), Zm.crop_box(EYE, 16, Zm.EYE_AT_PARTY))


if __name__ == "__main__":
    main()
