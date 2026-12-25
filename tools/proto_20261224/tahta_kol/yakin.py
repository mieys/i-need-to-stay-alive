import sys, os
from PIL import Image
import film
who, name, ts = sys.argv[1], sys.argv[2], sys.argv[3].split(",")
keys = sys.argv[4] if len(sys.argv) > 4 else "abc"
r = film.load(who); B = (130, 120, 390, 360); Z = 3
s = Image.new("RGB", (260 * Z * len(keys), 240 * Z * len(ts)))
for j, t in enumerate(ts):
    for i, k in enumerate(keys): s.paste(film.at(r, k, int(t)).crop(B).resize((260 * Z, 240 * Z), 0), (i * 260 * Z, j * 240 * Z))
s.save(os.path.join(film.O, name))
