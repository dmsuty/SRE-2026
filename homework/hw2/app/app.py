import json
import os
from urllib.parse import parse_qs, urlsplit
import signal
import socket
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

new_greeting = threading.Event()
ready = threading.Event()
ready.set()
greeting = f"hello {os.environ['VERSION']} {socket.gethostname()}"


class Handler(BaseHTTPRequestHandler):
    def reply(self, code, message, content_type="text/plain"):
        body = (message + "\n").encode()
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        url = urlsplit(self.path)
        if url.path == "/message":
            self.reply(200, "Hello, SRE!" if new_greeting.is_set() else "hello")
        elif url.path in ("/admin/feature", "/feature/status"):
            self.send_feature(url)
        elif self.path == "/":
            self.reply(200, greeting)
        elif self.path == "/live":
            self.reply(200, "alive")
        elif self.path == "/ready":
            if ready.is_set():
                self.reply(200, "ready")
            else:
                self.reply(503, "unready")
        else:
            self.reply(404, "not found")

    def send_feature(self, url):
        if url.path == "/admin/feature":
            if self.client_address[0] != "127.0.0.1":
                return self.reply(403, "local requests only")
            try:
                params = parse_qs(url.query, keep_blank_values=True, strict_parsing=True)
            except ValueError:
                return self.reply(400, "invalid query")
            if params == {"enabled": ["true"]}:
                new_greeting.set()
            elif params == {"enabled": ["false"]}:
                new_greeting.clear()
            else:
                return self.reply(400, "expected enabled=true or enabled=false")
        status = json.dumps({"new-greeting": new_greeting.is_set()})
        self.reply(200, status, "application/json")

    def do_POST(self):
        if self.path == "/unready":
            ready.clear()
        elif self.path == "/ready-on":
            ready.set()
        else:
            return self.reply(404, "not found")
        self.reply(200, "ok")


class Server(ThreadingHTTPServer):
    daemon_threads = False


def stop(signum, frame):
    ready.clear()
    threading.Thread(target=server.shutdown).start()


if __name__ == "__main__":
    with Server(("0.0.0.0", 8080), Handler) as server:
        signal.signal(signal.SIGTERM, stop)
        server.serve_forever()
