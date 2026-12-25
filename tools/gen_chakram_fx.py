# -*- coding: utf-8 -*-
"""ÇAKRAM (eski Bumerang) sanatı + özel efekti (madde 589, 2026-11-11).

Kullanıcı: "boomerang da artık chakram oluyor onunla değiştir ve chakram için yeni özel efekt hazırla".
Kaynak: assets/weapons/yeni/chakram.png (kullanıcının 32x32 çizimi, Desktop\\chakram.png birebir). Hepsi aynı sanat ızgarasında:
1 piksel = WeaponTierArt.WORLD_PX x SIZE_MULT["boomerang"] = 0,575 x 1,3 = 0,7475 dünya px (kafadaki ikonla aynı).

Efekt dili (2026-12-22 yenilendi): dolu, iki ucu sivrilen çelik hilaller (swoosh), dolu parlama ve konturlu kıymıklar; düz saydamlık
basamakları (dither / ince halka / artı işareti YOK); renkler çizimin kendi paletinden (çelik / buz / altın).

Çıktılar ("spin"/"whirl"/"mill" kare = dönüş açısı, kod kareyi açıya göre SEÇER; diğerleri "play" tek sefer):
  assets/weapons/chakram/spin_*   24 x 36x36 gövde (RotSprite)
  assets/fx/chakram/whirl_*       24 x 48x48 gövdenin arkasında dönen iki savrulma
  assets/fx/chakram/cut_*          9 x 88x88 isabet; kare merkezi = temas noktası, +x = uçuş yönü
  assets/fx/chakram/bite_*         6 x 44x44 testerenin her vuruşundaki küçük kesik
  assets/fx/chakram/ping_*         6 x 64x64 dönüş noktasında açılan savrulma
  assets/fx/chakram/catch_*        7 x 48x48 yakalama
  assets/fx/chakram/mill_*        24 x 96x96 Çelik Testere dişleri (boomerang_projectile.gd _mill)
Uçuş izi sayfa değil: shaders/cakram_iz.gdshader.
Çalıştırma: python -I tools/gen_chakram_fx.py [--onizleme <png>]   (sonra Godot --headless --import)
"""
import math
import os
import random
import re
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
from gen_perf_sprite_fx_tres import write_sprite_frames  # noqa: E402

SRC = os.path.join(ROOT, "assets", "weapons", "yeni", "chakram.png")
WDIR = os.path.join(ROOT, "assets", "weapons", "chakram")
FXDIR = os.path.join(ROOT, "assets", "fx", "chakram")

ROT_STEPS = 24
SPIN_CELL = 36
WHIRL_CELL = 48
CUT_CELL = 88
PING_CELL = 64
CATCH_CELL = 48
MILL_CELL = 96
FX_FPS = 30.0

## çizimin paleti
OUT = (7, 16, 24)
STEEL_D = (95, 108, 121)
STEEL = (122, 145, 160)
STEEL_L = (160, 195, 207)
ICE = (189, 248, 255)
ICE_L = (219, 255, 255)
WHITE = (255, 255, 255)
GOLD_D = (108, 91, 68)
GOLD = (173, 149, 100)
GOLD_L = (213, 191, 115)
GOLD_H = (251, 234, 123)
GOLD_W = (255, 255, 143)


# ------------------------------------------------------------------ RotSprite
def epx(im):
    """Scale2x/EPX (gen_weapon_fx_sprites.py ile aynı): kenarları yumuşatan 2x büyütme."""
    w, h = im.size
    src = im.load()
    out = Image.new("RGBA", (w * 2, h * 2))
    o = out.load()

    def g(x, y):
        return src[min(max(x, 0), w - 1), min(max(y, 0), h - 1)]

    for y in range(h):
        for x in range(w):
            P = g(x, y)
            A, B, C, D = g(x, y - 1), g(x + 1, y), g(x - 1, y), g(x, y + 1)
            o[2 * x, 2 * y] = A if (C == A and C != D and A != B) else P
            o[2 * x + 1, 2 * y] = B if (A == B and A != C and B != D) else P
            o[2 * x, 2 * y + 1] = C if (D == C and D != B and C != A) else P
            o[2 * x + 1, 2 * y + 1] = D if (B == D and B != A and D != C) else P
    return out


def rotsprite(im, deg):
    """Saat yönünde deg derece (Godot'nun pozitif dönüşü)."""
    up = epx(epx(im))
    rot = up.rotate(-deg, resample=Image.NEAREST, center=(up.width / 2, up.height / 2))
    w, h = im.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    r = rot.load()
    for y in range(h):
        for x in range(w):
            out.putpixel((x, y), r[x * 4 + 2, y * 4 + 2])
    return out


# ------------------------------------------------------------------ çizim yardımcıları (düz piksel, basamaklı saydamlık)
class Lay:
    def __init__(self, w, h):
        self.a = np.zeros((h, w, 4), np.float32)
        self.h, self.w = h, w
        yy, xx = np.mgrid[0:h, 0:w]
        self.X = xx + 0.5
        self.Y = yy + 0.5

    def paint(self, mask, col, alpha):
        """mask'teki piksellere col'u alpha ile 'over' boyar (alpha 0..1)."""
        if alpha <= 0.0:
            return
        al = np.where(mask, float(alpha), 0.0)[..., None]
        c = np.array(list(col) + [255.0], np.float32)
        self.a = self.a * (1.0 - al) + c * al

    def put(self, x, y, col, alpha=1.0):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            m = np.zeros((self.h, self.w), bool)
            m[y, x] = True
            self.paint(m, col, alpha)

    def line(self, x0, y0, x1, y1, col, alpha=1.0):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / max(1, n)
            self.put(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, col, alpha)

    def image(self):
        return Image.fromarray(np.clip(self.a, 0, 255).astype(np.uint8), "RGBA")


def band(v, steps=(1.0, 0.72, 0.46, 0.22)):
    """0..1 -> basamaklı saydamlık (dither yok)."""
    v = min(max(v, 0.0), 1.0)
    if v <= 0.0:
        return 0.0
    n = len(steps)
    return steps[min(n - 1, int((1.0 - v) * n))]


def polar(L, cx, cy):
    dx, dy = L.X - cx, L.Y - cy
    return np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx))  # y aşağı: açı artarken saat yönü


def behind(ang, ref):
    """ref açısından saat yönünün TERSİNE (geriye) kaç derece (0..360)."""
    return np.mod(ref - ang, 360.0)


def star4(L, cx, cy, size, core, arm, alpha=1.0):
    """4 köşeli yıldız: + kolları (size px), merkez 2x2 değil tek piksel + yanları."""
    if size <= 0:
        return
    for i in range(1, size + 1):
        c = arm if i > 1 else core
        for dx, dy in ((i, 0), (-i, 0), (0, i), (0, -i)):
            L.put(cx + dx, cy + dy, c, alpha)
    L.put(cx, cy, core, alpha)
    if size >= 3:
        for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            L.put(cx + dx, cy + dy, arm, alpha * 0.72)


def ring(L, cx, cy, r, col, alpha, width=1.0):
    rr, _ = polar(L, cx, cy)
    L.paint((rr >= r - width * 0.5) & (rr < r + width * 0.5), col, alpha)


# ------------------------------------------------------------------ gövde: 24 dönüş karesi
def spin_frames(art):
    pad = Image.new("RGBA", (SPIN_CELL, SPIN_CELL), (0, 0, 0, 0))
    off = (SPIN_CELL - art.width) // 2
    pad.paste(art, (off, off))
    return [rotsprite(pad, 360.0 * k / ROT_STEPS) for k in range(ROT_STEPS)]


# ------------------------------------------------------------------ savrulma hilali (2026-12-22, bütün çakram efektlerinin ortak dili)
## Kullanıcı: "çakramın efekti çok kötü ve uyumsuz". Eski set kopuk saydam karecikler + 1 px halka / artı işaretiydi. Yeni dil: DOLU,
## iki ucu sivrilen çelik hilaller; dış kenar beyaz, içe doğru buz -> çelik; koyu kontur yalnız hasar anında.
def swoosh(L, cx, cy, head, span, r_head, r_tail, thick, alphas=((0.0, 1.0),), outline=0.0, peak=0.22, pal=None):
    """head açısından (derece) dönüşün tersine span kadar uzanan hilal. thick = en kalın yer (peak konumunda), iki uçta 0."""
    white, light, mid, dark = pal or (WHITE, ICE, STEEL_L, STEEL)
    rr, ang = polar(L, cx, cy)
    d = behind(ang, head) / span
    on = d < 1.0
    dc = np.clip(d, 0.0, 1.0)
    prof = np.where(dc < peak, np.sqrt(np.clip(1.0 - (1.0 - dc / peak) ** 2, 0, 1)), np.clip(1.0 - (dc - peak) / (1.0 - peak), 0, 1) ** 0.85)
    th = thick * prof
    rout = r_head + (r_tail - r_head) * dc
    m = on & (rr < rout) & (rr >= rout - th) & (th > 0.6)
    k = (rout - rr) / np.maximum(th, 0.6)  # 0 dış kenar -> 1 iç
    if outline > 0.0:
        L.paint(_dilate(m) & ~m, OUT, outline)
    for i, (d0, a) in enumerate(alphas):
        d1 = alphas[i + 1][0] if i + 1 < len(alphas) else 1.01
        sel = m & (dc >= d0) & (dc < d1)
        L.paint(sel & (k >= 0.72), dark, a)
        L.paint(sel & (k >= 0.46) & (k < 0.72), mid, a)
        L.paint(sel & (k >= 0.2) & (k < 0.46), light, a)
        L.paint(sel & (k < 0.2), white, a)
    return m


def glint(L, cx, cy, r, core, rim, alpha=1.0, p=0.62):
    """Dolu, içbükey dört köşeli parlama."""
    if r <= 0:
        return
    x, y = np.abs(L.X - cx), np.abs(L.Y - cy)
    v = (x / r) ** p + (y / r) ** p
    L.paint(v < 1.0, rim, alpha)
    L.paint(v < 0.78, core, alpha)


def shard(L, x, y, vx, vy, size, light, dark):
    """Dolu çelik kıymığı: hız yönünde sivri üçgen, koyu konturlu."""
    if size < 1.0:
        return
    n = math.hypot(vx, vy) or 1.0
    ux, uy = vx / n, vy / n
    a = (L.X - x) * ux + (L.Y - y) * uy
    b = (L.X - x) * -uy + (L.Y - y) * ux
    m = (a > -size) & (a < size) & (np.abs(b) < (size - a) * 0.36)
    L.paint(_dilate(m) & ~m, OUT, 0.85)
    L.paint(m, dark, 1.0)
    L.paint(m & (b < 0.2), light, 1.0)


def _dilate(m):
    o = m.copy()
    o[1:, :] |= m[:-1, :]
    o[:-1, :] |= m[1:, :]
    o[:, 1:] |= m[:, :-1]
    o[:, :-1] |= m[:, 1:]
    return o


# ------------------------------------------------------------------ dönüş: gövdenin çevresinde iki büyük savrulma (arkada çizilir)
def whirl_frame(k):
    L = Lay(WHIRL_CELL, WHIRL_CELL)
    c = WHIRL_CELL / 2.0
    rot = 360.0 * k / ROT_STEPS
    rr, _ = polar(L, c, c)
    L.paint((rr < 16.0) & (rr >= 9.0), STEEL_L, 0.3)
    for i in range(2):
        swoosh(L, c, c, 8.0 + 180.0 * i + rot, 172.0, 21.5, 16.5, 8.0, ((0.0, 0.92), (0.42, 0.66), (0.72, 0.4)), peak=0.2)
    return L.image()


# ------------------------------------------------------------------ Çelik Testere: dönen dişler
## Dış kenar ~41,5 px x 0,7475 = ~31 dünya px = testerenin hasar yarıçapı (weapon_traits.gd "saw_radius" 32); geniş: 56 px = ~42 birim.
MILL_R = 42.0
MILL_WIDE_R = 56.0
MILL_WIDE_CELL = 128


def mill_frame(k, cell=MILL_CELL, r=MILL_R):
    L = Lay(cell, cell)
    c = cell / 2.0
    m = r / MILL_R
    rot = 360.0 * k / ROT_STEPS
    rr, _ = polar(L, c, c)
    L.paint(rr < r - 4.0, STEEL_L, 0.16)
    for i in range(4):
        swoosh(L, c, c, 45.0 + 90.0 * i + rot, 118.0, r, 21.0 * m, 11.0 * m, ((0.0, 1.0), (0.45, 0.72), (0.74, 0.44)), outline=0.0, peak=0.2)
    return L.image()


# ------------------------------------------------------------------ isabet: Çelik Kesik
## Kare merkezi = TEMAS noktası, +x = uçuş yönü (kod döndürür). Önce dolu parlama, sonra dönme yönünde (aşağı) savrulan kalın hilal +
## bir kare geriden gelen ikinci diş, ardından öne-aşağı fırlayan dolu çelik / altın kıymıklar.
CUT_R = 29.0
CUT_MAIN = [(4.0, 56.0, 9.0), (40.0, 100.0, 14.0), (58.0, 116.0, 13.0), (66.0, 100.0, 10.0), (70.0, 78.0, 7.0), (72.0, 52.0, 4.4), (73.0, 30.0, 2.4), None, None]
CUT_BACK = [None, None, (26.0, 58.0, 7.0), (46.0, 72.0, 7.5), (56.0, 60.0, 5.5), (60.0, 42.0, 3.6), None, None, None]
CUT_GLINT = [15.0, 11.0, 0, 0, 0, 0, 0, 0, 0]


def make_shards(seed=11):
    rng = random.Random(seed)
    out = []
    for deg, dist, size, gold in ((-34.0, 17.0, 3.2, True), (-8.0, 27.0, 4.6, False), (14.0, 18.0, 3.4, False), (30.0, 29.0, 5.0, True),
                                  (52.0, 21.0, 4.2, False), (72.0, 27.0, 3.6, False)):
        a = math.radians(deg + rng.uniform(-3.0, 3.0))
        out.append((math.cos(a), math.sin(a), dist, size, gold))
    return out


SHARDS = make_shards()


def cut_frame(f):
    L = Lay(CUT_CELL, CUT_CELL)
    c = CUT_CELL / 2.0
    ox = c - CUT_R + 6.0
    if CUT_BACK[f]:
        h, sp, th = CUT_BACK[f]
        swoosh(L, ox - 11.0, c, h, sp, CUT_R, CUT_R, th, outline=0.85, peak=0.42)
    if CUT_MAIN[f]:
        h, sp, th = CUT_MAIN[f]
        swoosh(L, ox, c, h, sp, CUT_R, CUT_R, th, outline=0.85, peak=0.42)
    if CUT_GLINT[f]:
        glint(L, c, c, CUT_GLINT[f], WHITE, GOLD_H)
    for (ux, uy, dist, size, gold) in SHARDS:
        t = (f - 2) / 6.0
        if t < 0.0:
            continue
        go = 10.0 + dist * (1.0 - (1.0 - t) ** 2)
        shard(L, c + ux * go, c + uy * go, ux, uy, size * (1.0 - t * t), GOLD_H if gold else WHITE, GOLD if gold else STEEL_L)
    return L.image()


# ------------------------------------------------------------------ testere kesiği: dönen dişlerin her vuruşunda çıkan küçük çizik
BITE_CELL = 44
BITE_R = 15.0
BITE = [(14.0, 48.0, 4.6), (44.0, 88.0, 6.4), (62.0, 84.0, 5.0), (72.0, 58.0, 3.4), (77.0, 32.0, 2.0), None]
BITE_SHARDS = ((-0.94, 0.34, 2.0), (0.62, 0.78, 2.4))


def bite_frame(f):
    L = Lay(BITE_CELL, BITE_CELL)
    c = BITE_CELL / 2.0
    if BITE[f]:
        h, sp, th = BITE[f]
        swoosh(L, c - BITE_R + 3.0, c, h, sp, BITE_R, BITE_R, th, outline=0.85, peak=0.42)
    t = (f - 1) / 5.0
    if t > 0.0:
        for ux, uy, size in BITE_SHARDS:
            go = 5.0 + 10.0 * (1.0 - (1.0 - t) ** 2)
            shard(L, c + ux * go, c + uy * go, ux, uy, size * (1.0 - t * t), WHITE, STEEL_L)
    return L.image()


# ------------------------------------------------------------------ dönüş noktası: çakram yön değiştirirken açılan savrulma
PING = [(40.0, 120.0, 20.0, 7.0), (110.0, 165.0, 23.0, 9.0), (175.0, 165.0, 25.5, 8.0), (225.0, 140.0, 27.0, 6.0), (260.0, 105.0, 28.0, 4.0),
        (284.0, 66.0, 28.5, 2.4)]


def ping_frame(f):
    L = Lay(PING_CELL, PING_CELL)
    c = PING_CELL / 2.0
    h, sp, r, th = PING[f]
    for i in range(2):
        swoosh(L, c, c, h + 180.0 * i, sp, r, r - 5.0, th, peak=0.25)
    return L.image()


# ------------------------------------------------------------------ yakalama: içe toplanan savrulma + dolu altın parlama
CATCH = [(20.0, 130.0, 21.0, 6.0), (100.0, 140.0, 17.0, 6.0), (180.0, 130.0, 12.0, 5.0), None, None, None, None]
CATCH_GLINT = [0, 0, 6.0, 13.0, 10.0, 6.5, 3.5]


def catch_frame(f):
    L = Lay(CATCH_CELL, CATCH_CELL)
    c = CATCH_CELL / 2.0
    if CATCH[f]:
        h, sp, r, th = CATCH[f]
        for i in range(2):
            swoosh(L, c, c, h + 180.0 * i, sp, r, r + 2.0, th, peak=0.25)
    glint(L, c, c, CATCH_GLINT[f], WHITE, GOLD_H)
    return L.image()


# ------------------------------------------------------------------ kayıt
def _read_uids(path):
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as fh:
        head = fh.read(600).split("\n")[:4]
    return [re.search(r'uid="uid://[^"]+"', ln) for ln in head if ln.startswith(("[gd_resource", "[ext_resource"))]


def _keep_uids(path, uids):
    """Yeniden üretim .tres'in uid'lerini düşürmesin."""
    if len(uids) != 2 or None in uids:
        return
    with open(path, encoding="utf-8") as fh:
        t = fh.read()
    t = t.replace('type="SpriteFrames" format=3]', 'type="SpriteFrames" format=3 %s]' % uids[0].group(0), 1)
    t = t.replace('type="Texture2D" path', 'type="Texture2D" %s path' % uids[1].group(0), 1)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(t)


def save_sheet(frames, out_dir, name, anim, fps, loop):
    w, h = frames[0].size
    sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        assert im.size == (w, h)
        bb = im.getbbox()
        if bb:
            assert bb[0] > 0 and bb[1] > 0 and bb[2] < w and bb[3] < h, "%s kare %d tuvale sığmıyor: %s" % (name, i, bb)
        sheet.paste(im, (i * w, 0))
    os.makedirs(out_dir, exist_ok=True)
    png = os.path.join(out_dir, "%s_sheet.png" % name)
    sheet.save(png)
    res = "res://" + os.path.relpath(png, ROOT).replace("\\", "/")
    tres = os.path.join(out_dir, "%s_frames.tres" % name)
    uids = _read_uids(tres)
    write_sprite_frames(tres, res, w, h, [(anim, (0, 0), len(frames), loop, float(fps))])
    _keep_uids(tres, uids)
    print("wrote", png, sheet.size, "kare", len(frames))
    return sheet


def preview(path, sheets):
    """Koyu çimen zemininde x6 önizleme (her sayfa bir satır)."""
    Z = 6
    rows = []
    for sh in sheets:
        rows.append(sh.resize((sh.width * Z, sh.height * Z), Image.NEAREST))
    W = max(r.width for r in rows)
    H = sum(r.height for r in rows) + 8 * len(rows)
    out = Image.new("RGBA", (W, H), (58, 84, 52, 255))
    y = 0
    for r in rows:
        out.alpha_composite(r, (0, y))
        y += r.height + 8
    out.save(path)
    print("önizleme", path)


def wide_sheet(path):
    sheet = Image.new("RGBA", (MILL_WIDE_CELL * ROT_STEPS, MILL_WIDE_CELL), (0, 0, 0, 0))
    for k in range(ROT_STEPS):
        sheet.paste(mill_frame(k, MILL_WIDE_CELL, MILL_WIDE_R), (k * MILL_WIDE_CELL, 0))
    sheet.save(path)
    print("geniş", path, sheet.size)
    return sheet


def main():
    if "--genis" in sys.argv:
        wide_sheet(sys.argv[sys.argv.index("--genis") + 1])
        return
    art = Image.open(SRC).convert("RGBA")
    assert art.size == (32, 32), art.size
    sheets = []
    sheets.append(save_sheet(spin_frames(art), WDIR, "spin", "spin", 0.0, False))
    sheets.append(save_sheet([whirl_frame(k) for k in range(ROT_STEPS)], FXDIR, "whirl", "spin", 0.0, False))
    sheets.append(save_sheet([cut_frame(f) for f in range(len(CUT_MAIN))], FXDIR, "cut", "play", FX_FPS, False))
    sheets.append(save_sheet([bite_frame(f) for f in range(len(BITE))], FXDIR, "bite", "play", FX_FPS, False))
    sheets.append(save_sheet([ping_frame(f) for f in range(len(PING))], FXDIR, "ping", "play", FX_FPS, False))
    sheets.append(save_sheet([catch_frame(f) for f in range(len(CATCH))], FXDIR, "catch", "play", FX_FPS, False))
    sheets.append(save_sheet([mill_frame(k) for k in range(ROT_STEPS)], FXDIR, "mill", "spin", 0.0, False))
    if "--onizleme" in sys.argv:
        preview(sys.argv[sys.argv.index("--onizleme") + 1], sheets)


if __name__ == "__main__":
    main()
