import os
from PIL import Image
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
def sheet(names, out, box, cols, k):
    w, h = int((box[2] - box[0]) * k), int((box[3] - box[1]) * k)
    s = Image.new("RGB", (w * cols, h * ((len(names) + cols - 1) // cols)))
    for i, n in enumerate(names):
        s.paste(Image.open(os.path.join(D, n + ".png")).convert("RGB").crop(box).resize((w, h), 1), ((i % cols) * w, (i // cols) * h))
    s.save(os.path.join(D, out))
sheet(["dovuscu_%s" % t for t in ("040", "098", "145", "170", "195", "250", "275", "290", "310")], "ozet_akis.png", (560, 100, 1360, 900), 3, 0.6)
sheet(["cin_420", "ayi_420", "peri_420", "araknea_420", "slime_420", "dovuscu_420"], "ozet_evcil.png", (420, 80, 1500, 980), 3, 0.55)
