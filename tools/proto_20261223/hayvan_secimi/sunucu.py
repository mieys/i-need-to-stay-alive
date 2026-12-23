import functools, http.server, json, os
D = os.path.dirname(os.path.abspath(__file__))
DOSYA = {"/secim": "secim.json", "/ozellik": "ozellikler.json", "/ozellik-deneme": "ozellikler_deneme.json"}

class H(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, *a):
        pass

    def do_GET(self):
        if self.path not in DOSYA:
            return super().do_GET()
        s = os.path.join(D, DOSYA[self.path])
        b = open(s, "rb").read() if os.path.exists(s) else b"{}"
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.end_headers()
        self.wfile.write(b)

    def do_POST(self):
        if self.path not in DOSYA or self.headers.get("Content-Type") != "application/json":
            return self.send_error(404)
        v = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        s = os.path.join(D, DOSYA[self.path])
        with open(s + ".tmp", "w", encoding="utf-8") as f:
            json.dump(v, f, ensure_ascii=False, indent=1)
        os.replace(s + ".tmp", s)
        self.send_response(204)
        self.end_headers()

http.server.ThreadingHTTPServer(("127.0.0.1", 8827), functools.partial(H, directory=os.path.join(D, "sayfa"))).serve_forever()
