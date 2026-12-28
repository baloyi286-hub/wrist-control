import json
import threading
import unittest
import urllib.request
import urllib.error
from http.server import ThreadingHTTPServer
from unittest.mock import patch
from server import Remote, handler, KEYS

class BridgeTests(unittest.TestCase):
    def setUp(self):
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), handler(Remote(None, True), "test-token"))
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.base = f"http://127.0.0.1:{self.server.server_port}"
    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
    def request(self, path, command=None, token="test-token"):
        data = None if command is None else json.dumps({"command": command}).encode()
        request = urllib.request.Request(self.base + path, data=data, headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"})
        with urllib.request.urlopen(request) as response:
            return json.load(response)
    def test_health_and_commands(self):
        self.assertTrue(self.request("/health")["ok"])
        for command in KEYS:
            self.assertEqual(self.request("/command", command)["message"], "Demo: " + command)
    def test_invalid_token(self):
        with self.assertRaises(urllib.error.HTTPError) as error:
            self.request("/health", token="wrong")
        self.assertEqual(error.exception.code, 401)
    def test_invalid_command(self):
        with self.assertRaises(urllib.error.HTTPError) as error:
            self.request("/command", "shell")
        self.assertEqual(error.exception.code, 400)
    def test_adb_mapping(self):
        with patch("server.subprocess.run") as run:
            Remote("test-tv").command("enter")
            self.assertEqual(run.call_args.args[0], ["adb", "-s", "test-tv", "shell", "input", "keyevent", "23"])
if __name__ == "__main__":
    unittest.main()
