import json, os, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
D = os.path.dirname(os.path.abspath(__file__))
PORT = 8814
KAYIT = os.path.join(D, "duzenleme.json")
IZIN = {"127.0.0.1:%d" % PORT, "localhost:%d" % PORT}

class H(BaseHTTPRequestHandler):
    def yolla(self, kod, veri=b"", tur="application/json; charset=utf-8"):
        self.send_response(kod); self.send_header("Content-Type", tur); self.send_header("Content-Length", str(len(veri)))
        self.send_header("Cache-Control", "no-store"); self.end_headers(); self.wfile.write(veri)
    def do_GET(self):
        if self.headers.get("Host") not in IZIN: return self.yolla(403)
        y = self.path.split("?")[0]
        if y in ("/", "/ruh_yolu_duzenle.html"):
            return self.yolla(200, open(os.path.join(D, "ruh_yolu_duzenle.html"), "rb").read(), "text/html; charset=utf-8")
        if y == "/durum":
            return self.yolla(200, open(KAYIT, "rb").read() if os.path.exists(KAYIT) else b"{}")
        self.yolla(404)
    def do_POST(self):
        o = self.headers.get("Origin", "")
        n = int(self.headers.get("Content-Length") or 0)
        if self.headers.get("Host") not in IZIN or o.replace("http://", "") not in IZIN or self.path != "/kaydet" or not 0 < n < 2000000: return self.yolla(403)
        try: v = json.loads(self.rfile.read(n))
        except ValueError: return self.yolla(400)
        if not isinstance(v, dict) or (v.get("durum") or {}).get("v") != 4: return self.yolla(409)
        with open(KAYIT + ".tmp", "w", encoding="utf8") as f: json.dump(v, f, ensure_ascii=False, indent=1)
        os.replace(KAYIT + ".tmp", KAYIT); self.yolla(200, b"{}")
    def log_message(self, *a): pass

ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
