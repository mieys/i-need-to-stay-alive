import json
import sys
h, c = (json.load(open("%s/%s.json" % (sys.argv[1], r))) for r in ("host", "client"))
t0 = next(x["t"] for x in c if x["f"])
print("t   evre(i/h) yigin(i/h) hava(i/h) bram_fark  yaratik_fark ort/maks  kayip_host(top)")
for x in c[::3]:
    y = min(h, key=lambda q: abs(q["t"] - x["t"]))
    ks = [k for k in x["e"] if k in y["e"]]
    d = [((x["e"][k][0] - y["e"][k][0]) ** 2 + (x["e"][k][1] - y["e"][k][1]) ** 2) ** .5 for k in ks] or [0]
    b = ((x["b"][0] - y["b"][0]) ** 2 + (x["b"][1] - y["b"][1]) ** 2) ** .5
    t = x["t"] - t0
    if -.2 < t < 4.5:
        print("%5.2f %d/%d %d/%d %d/%d %6.1f %6.1f/%5.1f %9.0f sersem=%d n=%d" % (t, x["f"], y["f"], x["p"], y["p"], x["air"], y["air"], b, sum(d) / len(d), max(d), sum(v[2] for v in y["e"].values()), sum(v[3] for v in y["e"].values()), len(ks)))
