from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
D = HERE / "doku"
_src = (HERE / "renklendir.py").read_text(encoding="utf8").replace("\nmain()\n", "\n")
G = {"__file__": str(HERE / "renklendir.py")}
exec(_src, G)
rgb_to_lab, lab_to_rgb = G["rgb_to_lab"], G["lab_to_rgb"]

src = np.asarray(Image.open(D / "kaynak_b.jpg").convert("RGB")).astype(np.float64)
N, B = 48, 10
tile = np.zeros((N, N, 3))
for y in range(N):
    for x in range(N):
        blk = src[y * B + 2:y * B + 8, x * B + 2:x * B + 8].reshape(-1, 3)
        tile[y, x] = np.median(blk, axis=0)
PAL4 = np.array([[0x30, 0x25, 0x21], [0x3b, 0x2e, 0x28], [0x52, 0x3c, 0x27], [0x63, 0x4b, 0x2b]], dtype=np.float64)
idx = ((tile.reshape(-1, 1, 3) - PAL4[None]) ** 2).sum(-1).argmin(1)
q = Image.fromarray(PAL4[idx].reshape(N, N, 3).astype(np.uint8))
q.save(D / "tahta_48.png")
pal = sorted({tuple(c) for c in np.asarray(q).reshape(-1, 3)})
print("renkler", ["#%02x%02x%02x" % c for c in pal])

a = np.asarray(q).astype(np.float64) / 255.0
edge_x = np.abs(a[:, 0] - a[:, -1]).mean()
edge_y = np.abs(a[0] - a[-1]).mean()
inner = np.abs(np.diff(a, axis=1)).mean()
print("kenar farki x %.3f y %.3f, ic ortalama %.3f" % (edge_x, edge_y, inner))

lab = rgb_to_lab(a)
lab_dk = lab.copy()
lab_dk[..., 0] *= 0.72
dark = lab_to_rgb(lab_dk)


def out(rgb, alpha, name):
    rgba = np.dstack([np.clip(rgb, 0, 1), np.full(rgb.shape[:2], alpha)])
    im = Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").resize((N * 3, N * 3), Image.NEAREST)
    im.save(D / name)


out(a, 0.88, "tahta_tam_3x.png")
out(dark, 0.88, "tahta_koyu_3x.png")
out(a, 0.5, "tahta_yari_3x.png")
lab_dk2 = lab.copy()
lab_dk2[..., 0] *= 0.55
out(lab_to_rgb(lab_dk2), 0.88, "tahta_koyu2_3x.png")
prev = Image.new("RGB", (N * 3 * 3, N * 3 * 2))
for i, nm in enumerate(["tahta_tam_3x.png", "tahta_koyu_3x.png"]):
    t = Image.open(D / nm).convert("RGB")
    for k in range(3):
        prev.paste(t, (k * N * 3, i * N * 3))
prev.save(Path(r"C:\Users\perva\AppData\Local\Temp\claude\s\187861497125\scratchpad\tahta_onizleme.png"))
