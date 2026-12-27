# «Internet» del banco: risponde 301 come http://1.1.1.1, senza chiudere per primo
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def do_GET(self):
        b = b"moved\n"; self.send_response(301); self.send_header("Location", "https://1.1.1.1/")
        self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def log_message(self, f, *a): open("/var/tmp/rete24/web.log", "a").write("%s:%d %s\n" % (*self.client_address, f % a))
ThreadingHTTPServer(("1.1.1.1", 80), H).serve_forever()
