"""Boss efekt prototipi cekimlerini birlestirir (boss_fx_capture.gd ciktisi out/<set>/).

  python -I tools/proto_20261123/boss_fx/boss_fx_sheet.py [--set gonca] [--only ring] [--sheet]
Cikti out/web/:
  <efekt>.webp  - SU AN | A | B yan yana, tetikleme anina hizali, gercek oyun zamani (25 kare/sn), kayipsiz-yakin WebP
  <efekt>_ozet.png (--sheet) - secili anlar (kendi kontrolum icin)
"""

import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
WEB = os.path.join(OUT, "web")
FONT = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "m5x7.ttf")

EFFECTS = {
    "gonca": ["ring", "drain", "blink", "poison"],
    "medusa": ["gaze", "snake", "dash", "petrify"],
}
POST = {"ring": 1150, "drain": 1100, "blink": 1650, "poison": 2150, "gaze": 1650, "snake": 950, "dash": 2050, "petrify": 2700}
LABEL = {"now": "ŞU AN", "A": "A", "B": "B"}
MAXW = {"gaze": 640, "dash": 640}


def arg(name, default=None):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default


def font(sz):
    try:
        return ImageFont.truetype(FONT, sz)
    except OSError:
        return ImageFont.load_default()


def nearest(tl, target):
    return min(range(len(tl)), key=lambda q: abs(tl[q] - target))


def main():
    sets = [arg("--set")] if arg("--set") else ["gonca", "medusa"]
    only = arg("--only")
    os.makedirs(WEB, exist_ok=True)
    for st in sets:
        src = os.path.join(OUT, st)
        jp = os.path.join(src, "zamanlar.json")
        if not os.path.exists(jp):
            continue
        z = json.load(open(jp, encoding="utf-8"))
        times, marks = z["times"], z["marks"]
        for eff in EFFECTS[st]:
            if only and eff not in only.split(","):
                continue
            codes = [c for c in ["now", "A", "B"] if "%s_%s" % (eff, c) in times]
            if not codes:
                continue
            first = Image.open(os.path.join(src, "%s_%s_000.png" % (eff, codes[0])))
            w, h = first.size
            mw = MAXW.get(eff, 520)
            s = min(1.0, mw / w)
            tw, th = int(w * s), int(h * s)
            head = 26
            step = 40
            frames = []
            for ms in range(-120, POST[eff], step):
                canvas = Image.new("RGB", (tw * len(codes) + 6 * (len(codes) - 1), th + head), (22, 18, 26))
                d = ImageDraw.Draw(canvas)
                for k, code in enumerate(codes):
                    clip = "%s_%s" % (eff, code)
                    tl = times[clip]
                    mi = int(marks[clip])
                    t0 = tl[mi] if mi < len(tl) else tl[-1]
                    i = nearest(tl, t0 + ms)
                    im = Image.open(os.path.join(src, "%s_%03d.png" % (clip, i))).convert("RGB")
                    if s < 1.0:
                        im = im.resize((tw, th), Image.LANCZOS)
                    x = k * (tw + 6)
                    canvas.paste(im, (x, head))
                    d.text((x + 6, -2), LABEL[code], fill=(236, 214, 170), font=font(32))
                frames.append(canvas)
            # sonda kisa bekleme: dongu basi belli olsun
            frames += [frames[-1]] * 6
            outp = os.path.join(WEB, "%s.webp" % eff)
            frames[0].save(outp, save_all=True, append_images=frames[1:], duration=step, loop=0, quality=90, method=5)
            print(eff, len(frames), "kare", canvas.size, "%.0f KB" % (os.path.getsize(outp) / 1024))
            if "--sheet" in sys.argv:
                sel = [int(x) for x in arg("--ms", "0,150,300,450,600,800,1000").split(",")]
                cw, ch = int(w * min(1.0, 420 / w)), int(h * min(1.0, 420 / w))
                sheet = Image.new("RGB", (cw * len(sel), (ch + 4) * len(codes)), (22, 18, 26))
                for r, code in enumerate(codes):
                    clip = "%s_%s" % (eff, code)
                    tl = times[clip]
                    t0 = tl[int(marks[clip])]
                    for n, ms in enumerate(sel):
                        im = Image.open(os.path.join(src, "%s_%03d.png" % (clip, nearest(tl, t0 + ms)))).convert("RGB").resize((cw, ch), Image.LANCZOS)
                        sheet.paste(im, (n * cw, r * (ch + 4)))
                sheet.save(os.path.join(WEB, "%s_ozet.png" % eff))


if __name__ == "__main__":
    main()
