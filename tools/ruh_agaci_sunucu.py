"""Ruh Ağacı düzenleyicisi için yerel sunucu (madde 956).

Depoyu http://127.0.0.1:8771 adresinden sunar (tools/ruh_agaci_duzenleyici.html sayfası scripts/meta_upgrades.gd'yi buradan okur) ve
TEK bir yazma ucu açar: POST /api/meta_upgrades {"orig": <açılıştaki metin>, "text": <yeni metin>}.
Diskteki dosya "orig" ile aynı değilse (editör / başka oturum değiştirmiş) yazmaz, 409 döner. Yalnız 127.0.0.1'e bağlanır.

Çalıştır:  python tools/ruh_agaci_sunucu.py   ->  http://localhost:8771/tools/ruh_agaci_duzenleyici.html
"""
import json
import os
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGET = os.path.join(ROOT, "scripts", "meta_upgrades.gd")
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8771


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def _reply(self, code, obj):
        body = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/api/meta_upgrades":  # sayfa bunu yoklar: yanıt varsa Kaydet doğrudan dosyaya yazar
            return self._reply(200, {"ok": True})
        return super().do_GET()

    def do_POST(self):
        if self.path != "/api/meta_upgrades":
            return self._reply(404, {"error": "bilinmeyen adres"})
        try:
            data = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))).decode("utf-8"))
            orig, text = data["orig"], data["text"]
        except Exception as e:  # bozuk istek
            return self._reply(400, {"error": "istek okunamadı: %s" % e})
        with open(TARGET, "r", encoding="utf-8", newline="") as f:
            now = f.read()
        if now != orig:
            return self._reply(409, {"error": "meta_upgrades.gd açıldıktan sonra başka yerde değişmiş; sayfayı yenile (F5)."})
        tmp = TARGET + ".tmp"
        with open(tmp, "w", encoding="utf-8", newline="") as f:
            f.write(text)
        os.replace(tmp, TARGET)
        return self._reply(200, {"ok": True})


if __name__ == "__main__":
    print("Ruh Ağacı düzenleyici: http://localhost:%d/tools/ruh_agaci_duzenleyici.html" % PORT)
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
