# Yeni evciller kontrol sayfasi (2026-12-08): assets/pets/<anahtar>/ sayfalari + SpriteFrames -> tek HTML (onizleme.html)
#   python -I tools/proto_20261208/yeni_petler/sayfa_uret.py
import base64
import io
import json
import os
import re
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
HERE = os.path.dirname(os.path.abspath(__file__))

KEYS = ["uzayli", "araknea", "cin", "paskalya", "balon", "damla"]
FLYING = {"cin", "balon"}

SRC_NOTE = {
    "uzayli": ("4 yönlü kaynak", "Olduğu gibi alındı (32x48 sürümü); oyunda %85 boyutta (VISUAL_SCALE)."),
    "araknea": ("4 yönlü kaynak", "Yarı boyuta küçültüldü (48x64 -> 24x32)."),
    "cin": ("4 yönlü kaynak", "Beyaz saçlı sürüm (djinn-002). Uçar."),
    "paskalya": ("4 yönlü kaynak", "Yarı boyuta küçültüldü (48x64 -> 24x32)."),
    "balon": ("ön yüzlü minik", "Aşağı = yüz ortaya alındı (önden bakar); sağ = kaynak, sol = ayna; yukarı = yüz silindi. Uçar."),
    "damla": ("ön yüzlü minik", "Aşağı = simetrik ön yüz; sağ/sol = tek gözlü profil (göbek öne kayar); yukarı = gözsüz sırt. Yürüme = zıplama döngüsü."),
}


def catalog():
    src = open(os.path.join(ROOT, "scripts", "pet_catalog.gd"), encoding="utf-8").read()
    names = dict(re.findall(r'"([a-z_]+)": "([^"]+)"', src.split("const STATS")[0].split("const NAMES")[1]))
    desc_block = src.split("const DESCRIPTIONS := {")[1].split("\n}")[0]
    descs = dict(re.findall(r'\t"([a-z_]+)": "([^"]+)"', desc_block))
    scale_block = src.split("const VISUAL_SCALE := ")[1].split("\n")[0]
    scales = {k: float(v) for k, v in re.findall(r'"([a-z_]+)": ([\d.]+)', scale_block)}
    return names, descs, scales


def b64(im):
    buf = io.BytesIO()
    im.save(buf, "PNG")
    return "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()


def parse_frames(path):
    txt = open(path, encoding="utf-8").read()
    ext = dict((i, p) for p, i in re.findall(r'\[ext_resource type="Texture2D"[^\]]*path="([^"]+)" id="([^"]+)"\]', txt))
    subs = {}
    for sid, atlas, x, y, w, h in re.findall(r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\natlas = ExtResource\("([^"]+)"\)\nregion = Rect2\(([\d.]+), ([\d.]+), ([\d.]+), ([\d.]+)\)', txt):
        subs[sid] = (ext[atlas], int(float(x)), int(float(y)), int(float(w)), int(float(h)))
    anims = {}
    res = txt.split("[resource]")[1]
    for block in re.findall(r'\{\s*"frames":\s*\[(.*?)\],\s*"loop":\s*(?:true|false),\s*"name":\s*&"([a-z_]+)",\s*"speed":\s*([\d.]+)\s*\}', res, re.S):
        ids = re.findall(r'SubResource\("([^"]+)"\)', block[0])
        anims[block[1]] = {"f": [subs[i][1:3] for i in ids], "fps": float(block[2]), "tex": subs[ids[0]][0] if ids else "", "w": subs[ids[0]][3] if ids else 0, "h": subs[ids[0]][4] if ids else 0}
    return anims


def main():
    names, descs, scales = catalog()
    pets = []
    for i, k in enumerate(KEYS):
        sheet = Image.open(os.path.join(ROOT, "assets", "pets", k, k + "_sheet.png")).convert("RGBA")
        anims = parse_frames(os.path.join(ROOT, "assets", "pets", k, k + "_frames.tres"))
        a0 = anims["idle_down"]
        pets.append({"n": i + 1, "key": k, "name": names.get(k, k), "desc": descs.get(k, ""), "src": SRC_NOTE[k][0], "note": SRC_NOTE[k][1],
                     "fly": k in FLYING, "k": scales.get(k, 1.0), "img": b64(sheet), "w": a0["w"], "h": a0["h"],
                     "a": {n: {"f": v["f"], "fps": v["fps"]} for n, v in anims.items()}})
    talha = parse_frames(os.path.join(ROOT, "assets", "characters", "talha_frames.tres"))
    ref = {}
    for clip in ("idle_down", "walk_down"):
        a = talha[clip]
        tex = Image.open(os.path.join(ROOT, a["tex"].replace("res://", ""))).convert("RGBA")
        strip = Image.new("RGBA", (a["w"] * len(a["f"]), a["h"]))
        for j, (x, y) in enumerate(a["f"]):
            strip.paste(tex.crop((x, y, x + a["w"], y + a["h"])), (j * a["w"], 0))
        bb = strip.getbbox()
        ref[clip] = {"img": b64(strip), "w": a["w"], "h": a["h"], "n": len(a["f"]), "fps": a["fps"], "pad": a["h"] - bb[3]}
    tpl = open(os.path.join(HERE, "sablon.html"), encoding="utf-8").read()
    html = tpl.replace("/*PETS*/[]", json.dumps(pets, ensure_ascii=False)).replace("/*REF*/{}", json.dumps(ref))
    out = os.path.join(HERE, "onizleme.html")
    open(out, "w", encoding="utf-8", newline="\n").write(html)
    print(out, len(html))


if __name__ == "__main__":
    main()
