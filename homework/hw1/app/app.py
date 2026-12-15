import os
import signal
import socket
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ready = threading.Event()
ready.set()
greeting = f"hello {os.environ['VERSION']} {socket.gethostname()}"


class Handler(BaseHTTPRequestHandler):
    def reply(self, code, message):
        body = (message + "\n").encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/":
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


with Server(("0.0.0.0", 8080), Handler) as server:
    signal.signal(signal.SIGTERM, stop)
    server.serve_forever()
