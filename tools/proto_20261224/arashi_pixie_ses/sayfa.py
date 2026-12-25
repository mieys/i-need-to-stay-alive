import base64, io, json, os, re, sys, zipfile
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
R = lambda p: os.path.join(ROOT, p)
b64 = lambda b: base64.b64encode(b).decode()
zp = zipfile.ZipFile(sys.argv[1])
Z = "arashi_pixie_ses_paketi/sesler/"

YENI = {
    "q1": ("arashi_ken/q1_sag_yumruk/Wind Spell Impact 5.wav", 1), "q1i": ("arashi_ken/q1_sag_yumruk/isabet/punch 2.wav", -2),
    "q2": ("arashi_ken/q2_sol_yumruk/Wind Spell Impact 1.wav", 1), "q2i": ("arashi_ken/q2_sol_yumruk/isabet/punch 9.wav", 0),
    "q3": ("arashi_ken/q3_alkis/slap 7.wav", 3), "e": ("arashi_ken/e_takla/15_human_dash_2.wav", 0),
    "h1": ("arashi_ken/hava_q1_ucan_tekme/Wind Spell Impact 4.wav", 2), "h1i": ("arashi_ken/hava_q1_ucan_tekme/isabet/table hit 1.wav", -2),
    "h2": ("arashi_ken/hava_q2_donen_tekme/17_orc_atk_sword_3.wav", 2), "h2i": ("arashi_ken/hava_q2_donen_tekme/isabet/punch soft thud 8.wav", 0),
    "h3": ("arashi_ken/hava_q3_yere_carpma/swoosh 8.wav", 3), "r1": ("arashi_ken/r_baslangic/Wind Spell Impact 4.wav", 0),
    "rl": ("arashi_ken/r_dongu/Ambiance_Wind_Forest_Loop_Stereo.wav", -10), "r2": ("arashi_ken/r_bitis/Wind Spell Impact 3.wav", 0),
    "r2i": ("arashi_ken/r_bitis/dusus/body fall 6.wav", -2),
    "pq": ("pixie/q_peri_isiltisi/cartoon-wink-sparkle.wav", -2), "pe": ("pixie/e_kanat_ruzgari/swoosh 8.wav", -4),
    "pr": ("pixie/r_dilek_acilis/cartoon-wink-sparkle.wav", -5), "prq": ("pixie/r_q_guc_dilegi/summoning-spell.wav", -5),
    "pre": ("pixie/r_e_sifa_dilegi/healing-spell.wav", -6),
}
ESKI = {"sav": "matthew/q_savurma.wav", "y1": "pets/dovuscu/kedi_yumruk_1.wav", "y2": "pets/dovuscu/kedi_yumruk_2.wav",
        "gol": "skills/shaman_golem_q.wav", "lyra": "lyra/hortum_loop.ogg", "guc": "level_guclenme.wav", "sivis": "skills/elara_evasion.wav",
        "mel": "skills/melek_ulti.wav", "oak": "skills/oakley_bond.wav"}

ses = {}
for k, (p, db) in YENI.items():
    ses[k] = {"ad": os.path.basename(p)[:-4], "db": db, "isabet": k.endswith("i"), "b": b64(zp.read(Z + p))}
for k, p in ESKI.items():
    ses[k] = {"ad": os.path.basename(p)[:-4], "db": 0, "eski": True, "b": b64(open(R("assets/audio/" + p), "rb").read())}

img, serit = {}, {}


def png(im):
    o = io.BytesIO()
    im.save(o, "PNG", optimize=True)
    return "data:image/png;base64," + b64(o.getvalue())


def kareler(tres, anim):
    t = open(R(tres), encoding="utf8").read()
    ext = {i: q for q, i in re.findall(r'\[ext_resource type="Texture2D"[^\]]*?path="([^"]+)"[^\]]*? id="([^"]+)"', t)}
    sub = {m[1]: (ext[m[2]], [int(float(x)) for x in m[3].split(",")]) for m in re.finditer(
        r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\s*atlas = ExtResource\("([^"]+)"\)\s*region = Rect2\(([^)]+)\)', t)}
    for m in re.finditer(r'\{\s*"frames": \[(.*?)\],\s*"loop": (\w+),\s*"name": &"([^"]+)",\s*"speed": ([\d.]+)', t, re.S):
        if m[3] == anim:
            return [sub[i] for i in re.findall(r'SubResource\("([^"]+)"\)', m[1])], m[2] == "true", float(m[4])
    raise KeyError(tres + " " + anim)


def ekle(ad, tres, anim):
    fr, loop, fps = kareler(tres, anim)
    w, h = fr[0][1][2:]
    o = Image.new("RGBA", (w * len(fr), h))
    for i, (p, (x, y, fw, fh)) in enumerate(fr):
        o.paste(Image.open(R(p[6:])).convert("RGBA").crop((x, y, x + fw, y + fh)), (i * w, 0))
    img[ad] = png(o)
    serit[ad] = {"n": len(fr), "w": w, "h": h, "fps": fps, "loop": loop}


for a in ["idle", "punchr", "punchl", "clap", "flip", "kick", "spink", "slam", "spin"]:
    ekle("ark_" + a, "assets/characters/arashi_frames.tres", a + "_right")
for a in ["idle", "power", "shrug", "fly"]:
    ekle("pix_" + a, "assets/characters/pixie_frames.tres", a + "_down")
for ad, f in {"yumruk": "yumruk", "alkis": "alkis", "patlama": "patlama_130", "tekme": "tekme", "savurma": "savurma", "esinti": "esinti",
              "hortum_arka": "hortum_arka", "hortum_on": "hortum_on"}.items():
    ekle(ad, f"assets/fx/arashi/{f}_frames.tres", "play")
sl = Image.open(R("visuals/Yaratıklar/Tüm Yaratıklar/Slime 1/PNG/Slime1/With_shadow/Slime1_Walk_with_shadow.png")).convert("RGBA").crop((0, 128, 512, 192))
img["slime"], serit["slime"] = png(sl), {"n": 8, "w": 64, "h": 64, "fps": 8, "loop": True}
si = Image.open(R(sys.argv[2])).convert("RGBA")
si = si.crop(si.getbbox())
img["silah"], serit["silah"] = png(si), {"n": 1, "w": si.width, "h": si.height, "fps": 1, "loop": True}
for n in ["kilic", "sarmal", "dilek"]:
    img[n] = png(Image.open(R(f"assets/fx/pixie/{n}.png")).convert("RGBA"))
for n in ["arashi_yumruk", "arashi_takla", "arashi_kasirga", "pixie_isilti", "pixie_kanat", "pixie_dilek", "pixie_dilek_guc", "pixie_dilek_sifa"]:
    img["i_" + n] = png(Image.open(R(f"assets/skills/{n}_icon.png")).convert("RGBA").resize((48, 48), 0))

data = json.dumps({"ses": ses, "img": img, "serit": serit, "silahk": 26 / max(si.size)}, ensure_ascii=False)
h = open(os.path.join(HERE, "sablon.html"), encoding="utf8").read()
h = h.replace("@@FONT@@", b64(open(R("assets/fonts/m5x7.ttf"), "rb").read())).replace("@@DATA@@", data)
open(os.path.join(HERE, "index.html"), "w", encoding="utf8").write(h)
print(round(len(h) / 1e6, 2), "MB", si.size)
