import base64, io, json, os, sys
from PIL import Image
SRC, DOG, OUT = sys.argv[1:4]
P = {"penguen_yavrusu": ["penguin_baby"], "fok": ["seal"], "kaplumbaga": ["turtle"], "yengec": ["crab"], "ari": ["bee"],
     "baykus": ["owl_fly", "owl_sit"], "papagan": ["parrot_fly", "parrot_sit"], "goril": ["gorilla"], "kanguru": ["kangaroo"]}
def tasi(im, fw, fh, satirlar, seq):
    fr = {k: [im.crop((s * fw, r * fh, (s + 1) * fw, (r + 1) * fh)) for s in seq] for k, r in satirlar.items()}
    b = [x.getbbox() for v in fr.values() for x in v]
    assert all(b)
    x0, y0, x1, y1 = min(q[0] for q in b), min(q[1] for q in b), max(q[2] for q in b), max(q[3] for q in b)
    w, h = x1 - x0, y1 - y0
    o = Image.new("RGBA", (w * len(seq), h * len(fr)))
    for j, v in enumerate(fr.values()):
        for i, x in enumerate(v):
            o.paste(x.crop((x0, y0, x1, y1)), (i * w, j * h))
    f = io.BytesIO(); o.save(f, "PNG")
    return dict(w=w, h=h, n=len(seq), yon=list(fr), src="data:image/png;base64," + base64.b64encode(f.getvalue()).decode())
Y = dict(asagi=0, sol=1, sag=2, yukari=3)
TERS = dict(asagi=0, sol=2, sag=1, yukari=3)
SAG_SOL_TERS = {"kaplumbaga"}
out = {}
for k, fs in P.items():
    ims = [Image.open(os.path.join(SRC, f + ".png")).convert("RGBA") for f in fs]
    out[k] = [tasi(i, i.width // 3, i.height // 4, TERS if k in SAG_SOL_TERS else Y, (0, 1, 2, 1)) for i in ims]
d = Image.open(DOG).convert("RGBA")
out["kopek"] = [tasi(d, 48, 48, dict(sag=2), (0, 1, 2, 3))]
json.dump(out, open(OUT, "w"))
print({k: [(q["w"], q["h"]) for q in v] for k, v in out.items()})
