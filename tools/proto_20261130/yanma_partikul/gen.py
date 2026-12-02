# Yanma efekti -> minik ateş partikülleri: 2 prototip (2026-11-30, OYUNA BAĞLI DEĞİL).
# Gündüz parıltı kuralı: hale = shaders/fx_pixel_glow.gdshader formülü (efektin kendi rengi, sanat pikseli
# ızgarasında 2 ve 4 px halkada 8+8 örnek, alfa karesi, glow 0.55, nefes), karanlığa bağlı değil -> gündüz çimeninde.
# Palet = bugünkü yanma alevi (assets/fx/burn/yanma_gif_sheet.png). Dither yok, 1 sanat px.
# Çıktı: out/karsilastirma.gif (Şimdiki / A / B), out/a.gif, out/b.gif
import math, random, os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(os.path.dirname(__file__), "out")
os.makedirs(OUT, exist_ok=True)

GOB = os.path.join(ROOT, "visuals/Yaratıklar/Tüm Yaratıklar/Goblin 1/PNG/Goblin1/With_shadow/Idle0_with_shadow.png")
GRASS = os.path.join(ROOT, "assets/tiles/ground_tile.png")
BURN = os.path.join(ROOT, "assets/fx/burn/yanma_gif_sheet.png")

# yanma alevi paleti (sıcaktan soğuğa)
CREAM = (255, 255, 186)
YEL = (248, 215, 81)
ORA = (241, 148, 0)
DORA = (215, 92, 8)
RED = (189, 18, 25)
DRED = (133, 12, 27)
RAMP = [CREAM, YEL, ORA, DORA, RED, DRED]

FPS = 12
LOOP = 3.0
NF = int(FPS * LOOP)
W, H = 64, 64
SCALE = 4
GLOW, CORE, BREATH = 0.55, 0.22, 5.0

gob_sheet = Image.open(GOB).convert("RGBA")
GOB_FR = [gob_sheet.crop((i * 64, 0, i * 64 + 64, 64)) for i in range(4)]
grass = Image.open(GRASS).convert("RGBA").crop((40, 40, 40 + W, 40 + H))
burn_sheet = Image.open(BURN).convert("RGBA")
BURN_FR = [burn_sheet.crop((i * 13, 0, i * 13 + 13, 28)) for i in range(10)]

# yaratığın gövdesi (opak pikseller, gölge hariç)
body = [(x, y) for y in range(64) for x in range(64) if GOB_FR[0].getpixel((x, y))[3] == 255]
BX0 = min(p[0] for p in body); BX1 = max(p[0] for p in body)
BY0 = min(p[1] for p in body); BY1 = max(p[1] for p in body)
# kenar pikselleri (komşusu saydam olan): alevcikler siluetin üstüne oturur
body_set = set(body)
edge_top = [p for p in body if (p[0], p[1] - 1) not in body_set]


def ramp_color(t):
    """t 0..1 yaşam -> palet basamağı (geçiş yok, düz ton)."""
    i = min(len(RAMP) - 1, int(t * len(RAMP)))
    return RAMP[i]


def ember_color(u):
    """kor: uzun parlak evre, kırmızı yalnız son %15."""
    if u < 0.12: return CREAM
    if u < 0.35: return YEL
    if u < 0.65: return ORA
    if u < 0.85: return DORA
    return RED


def glow_composite(base, fx, breath_t):
    """base RGBA arka plan (yaratık dahil), fx RGBA partikül katmanı -> fx_pixel_glow formülü."""
    bw, bh = fx.size
    fp = fx.load(); bp = base.load()
    out = base.copy(); op = out.load()
    breath = 0.85 + 0.15 * math.sin(breath_t * BREATH)
    dirs = []
    for k in range(8):
        a = k * 0.785398
        d = (math.cos(a), math.sin(a))
        dirs.append(((math.floor(d[0] * 2 + 0.5), math.floor(d[1] * 2 + 0.5)),
                     (math.floor(d[0] * 4 + 0.5), math.floor(d[1] * 4 + 0.5))))
    for y in range(bh):
        for x in range(bw):
            hr = hg = hb = 0.0
            for (ax, ay), (cx, cy) in dirs:
                for (dx, dy, wgt) in ((ax, ay, 0.09), (cx, cy, 0.035)):
                    sx, sy = x + dx, y + dy
                    if 0 <= sx < bw and 0 <= sy < bh:
                        r, g, b, al = fp[sx, sy]
                        if al:
                            a2 = (al / 255.0) ** 2 * wgt
                            hr += r * a2; hg += g * a2; hb += b * a2
            k = GLOW * breath
            hr *= k; hg *= k; hb *= k
            r, g, b, al = fp[x, y]
            fa = al / 255.0
            br, bg, bb, _ = bp[x, y]
            m = 1.0 - fa * (1.0 - CORE)
            nr = br * (1 - fa) + r * fa + hr * m
            ng = bg * (1 - fa) + g * fa + hg * m
            nb = bb * (1 - fa) + b * fa + hb * m
            op[x, y] = (min(255, int(nr)), min(255, int(ng)), min(255, int(nb)), 255)
    return out


def base_frame(f):
    img = grass.copy()
    g = GOB_FR[(f // 3) % 4]
    img.alpha_composite(g)
    return img


# ---------------- A: KOR SERPİNTİSİ ----------------
# gövdeden tek piksel korlar kalkar, hafif sallanarak yükselir, renk krem -> koyu kırmızı, söner.
rngA = random.Random(7)
A_PARTS = []
for i in range(54):  # 3 sn'de 54 kor = saniyede 18
    t0 = i * LOOP / 54 + rngA.uniform(-0.04, 0.04)
    x = rngA.randint(BX0 + 2, BX1 - 2)
    col = [p[1] for p in body if p[0] == x]
    col = [c for c in col if c <= BY0 + 20]  # baş + gövde (gölge/bacak değil)
    y = rngA.randint(min(col) + 2, max(col)) if col else BY0 + 12
    A_PARTS.append(dict(t0=t0 % LOOP, x=x, y=y, life=rngA.uniform(0.6, 1.0), rise=rngA.uniform(12, 20),
                        sway=rngA.uniform(0.6, 1.4), ph=rngA.uniform(0, 6.28), tall=rngA.random() < 0.45))


def fx_a(t):
    fx = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = fx.load()
    for p in A_PARTS:
        age = (t - p["t0"]) % LOOP
        if age >= p["life"]:
            continue
        u = age / p["life"]
        x = round(p["x"] + p["sway"] * math.sin(p["ph"] + age * 9.0))
        y = round(p["y"] - p["rise"] * (1 - (1 - u) ** 1.6))
        c = ember_color(u)
        # boy küçülür: doğuşta 2x2 (sıcak çekirdek + turuncu kenar), sonra 1x2 kuyruk, sonunda 1x1
        pts = [(x, y, c)]
        if p["tall"] and u < 0.3:
            k = ember_color(min(1, u + 0.35))
            pts += [(x + 1, y, k), (x, y + 1, k), (x + 1, y + 1, ember_color(min(1, u + 0.55)))]
        elif u < 0.6:
            pts.append((x, y + 1, ember_color(min(1, u + 0.3))))
        for qx, qy, qc in pts:
            if 0 <= qx < W and 0 <= qy < H:
                px[qx, qy] = qc + (255,)
    return fx


# ---------------- B: MİNİK ALEV DİLLERİ ----------------
# siluetin üst kenarına oturan 3 minik alev (3 px eni, 3-6 px boy) titrer, ara sıra yer değiştirir; uçlarından tek kor kopar.
rngB = random.Random(11)
# Goblin 1 idle karesinde elle seçilen 3 nokta: baş tepesi, sağ omuz, sol kalça (yaratık başına sabit; oyunda body_rect oranı)
FLAME_SPOTS = [(BX0 + 10, BY0 + 2), (BX0 + 16, BY0 + 14), (BX0 + 7, BY0 + 19)]
B_FLAMES = []
for i, s in enumerate(FLAME_SPOTS):
    B_FLAMES.append(dict(x=s[0], y=s[1] + 1, ph=rngB.uniform(0, 6.28), sp=rngB.uniform(13, 18),
                         on=(i * 1.0 + 0.3, 2.2) if i else None))
B_EMBERS = []
for i in range(12):
    f = B_FLAMES[i % 3]
    B_EMBERS.append(dict(t0=(i * LOOP / 12 + rngB.uniform(0, 0.1)) % LOOP, x=f["x"] + rngB.randint(-1, 1), y=f["y"] - 5,
                         life=rngB.uniform(0.35, 0.6), rise=rngB.uniform(4, 8), ph=rngB.uniform(0, 6)))


FLAMELET = {  # tabandan yukarı satırlar, 3 px en; . = boş
    4: ["RCR", "OYO", ".O.", ".R."],
    5: ["RCR", "OCO", "OYO", ".O.", ".R."],
    6: ["RCR", "OCO", "OYO", "RYR", ".O.", ".R."],
}
FCOL = {"C": CREAM, "Y": YEL, "O": ORA, "D": DORA, "R": RED}


def draw_flamelet(px, x, base_y, h, lean):
    rows = FLAMELET[max(4, min(6, h))]
    for k, row in enumerate(rows):
        y = base_y - k
        sx = x + (lean if k >= len(rows) - 2 else 0)
        for dx, ch in zip((-1, 0, 1), row):
            if ch != "." and 0 <= sx + dx < W and 0 <= y < H:
                px[sx + dx, y] = FCOL[ch] + (255,)


def draw_flamelet_old(px, x, base_y, h, lean):
    """3 px enli minik alev: alt krem çekirdek, üstte sarı -> turuncu -> kırmızı uç; lean = uç kayması."""
    for k in range(h):  # k = tabandan yukarı
        y = base_y - k
        u = k / max(1, h - 1)
        sx = x + (lean if u > 0.6 else 0)
        if u < 0.25:
            row = [(-1, ORA), (0, CREAM), (1, ORA)]
        elif u < 0.55:
            row = [(-1, DORA), (0, YEL), (1, DORA)] if h > 4 else [(0, YEL)]
        elif u < 0.85:
            row = [(0, ORA)]
        else:
            row = [(0, RED)]
        for dx, c in row:
            if 0 <= sx + dx < W and 0 <= y < H:
                px[sx + dx, y] = c + (255,)


def fx_b(t):
    fx = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = fx.load()
    for f in B_FLAMES:
        if f["on"]:
            st, ln = f["on"]
            if (t - st) % LOOP > ln:
                continue
        flick = math.sin(f["ph"] + t * f["sp"]) + 0.5 * math.sin(f["ph"] * 2 + t * f["sp"] * 1.7)
        h = 5 + round(0.9 * flick)  # 4..6
        lean = 1 if math.sin(f["ph"] + t * 7.0) > 0.55 else (-1 if math.sin(f["ph"] + t * 7.0) < -0.55 else 0)
        draw_flamelet(px, f["x"], f["y"], h, lean)
    for e in B_EMBERS:
        age = (t - e["t0"]) % LOOP
        if age >= e["life"]:
            continue
        u = age / e["life"]
        x = round(e["x"] + 0.8 * math.sin(e["ph"] + age * 10))
        y = round(e["y"] - e["rise"] * u)
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = ramp_color(0.3 + 0.7 * u) + (255,)
    return fx


def frame_now(f):
    """bugünkü yanma alevi (yer alevi, ayak dibinde) - kıyas için; parıltısı yok (oyunda da yok)."""
    img = base_frame(f)
    bf = BURN_FR[(f * 2) % 10]  # 60 ms kare ~ 12 fps'te 2 kare atla
    cx = (BX0 + BX1) // 2
    img.alpha_composite(bf, (cx - 6, BY1 - 2 - 28 + 2))
    return img


def upscale(im):
    return im.resize((im.width * SCALE, im.height * SCALE), Image.NEAREST)


frames_now, frames_a, frames_b, frames_cmp = [], [], [], []
for f in range(NF):
    t = f / FPS
    a = upscale(glow_composite(base_frame(f), fx_a(t), t))
    b = upscale(glow_composite(base_frame(f), fx_b(t), t))
    n = upscale(frame_now(f))
    frames_a.append(a); frames_b.append(b); frames_now.append(n)
    gap = 8
    cmp = Image.new("RGBA", (n.width * 3 + gap * 2, n.height), (24, 20, 28, 255))
    cmp.paste(n, (0, 0)); cmp.paste(a, (n.width + gap, 0)); cmp.paste(b, (2 * (n.width + gap), 0))
    frames_cmp.append(cmp)


def save(frames, name):
    p = os.path.join(OUT, name)
    fr = [x.convert("RGB").quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE) for x in frames]
    fr[0].save(p, save_all=True, append_images=fr[1:], duration=int(1000 / FPS), loop=0, disposal=1, optimize=False)
    print(p)


save(frames_cmp, "karsilastirma.gif")
save(frames_now, "simdiki.gif")
save(frames_a, "a_kor_serpintisi.gif")
save(frames_b, "b_minik_alev_dilleri.gif")
frames_cmp[6].convert("RGB").save(os.path.join(OUT, "kare.png"))
