import json
import os
import threading
import unittest
from http.client import HTTPConnection

os.environ["VERSION"] = "test"
import app


class FeatureTests(unittest.TestCase):
    def setUp(self):
        self.addCleanup(app.new_greeting.clear)
        self.server = app.Server(("127.0.0.1", 0), app.Handler)
        worker = threading.Thread(target=self.server.serve_forever, args=(0.02,))
        worker.start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(worker.join)
        self.addCleanup(self.server.shutdown)

    def get(self, path, expected=200):
        conn = HTTPConnection(*self.server.server_address, timeout=2)
        try:
            conn.request("GET", path)
            response = conn.getresponse()
            self.assertEqual(response.status, expected)
            return response.read().decode().strip()
        finally:
            conn.close()

    def check_state(self, enabled):
        self.assertEqual(self.get("/message"), "Hello, SRE!" if enabled else "hello")
        self.assertEqual(json.loads(self.get("/feature/status")), {"new-greeting": enabled})

    def test_initially_off(self):
        self.check_state(False)

    def test_switch_both_ways(self):
        for value in ("true", "true", "false"):
            self.get("/admin/feature?enabled=" + value)
            self.check_state(value == "true")

    def test_invalid_input_preserves_state(self):
        self.get("/admin/feature?enabled=true")
        for query in ("", "?enabled", "?enabled=", "?enabled=1", "?other=true",
                      "?enabled=false&enabled=true", "?enabled=false&x=y"):
            with self.subTest(query=query):
                self.get("/admin/feature" + query, 400)
                self.check_state(True)
