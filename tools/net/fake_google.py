#!/usr/bin/env python3
"""A stand-in for Google's two sign-in addresses (D-088), for tests only.
A code looks like NAME.RANDOM, works once, and belongs to the player NAME.
The player "liar" has codes that Google refuses; "slow" never gets an answer.
  python3 tools/net/fake_google.py PORT
"""
import json
import sys
import time
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

CLIENT = {"client_id": "123-test.apps.googleusercontent.com", "client_secret": "test+secret/&="}
used = set()


class Google(BaseHTTPRequestHandler):
    def reply(self, status, data):
        body = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        text = self.rfile.read(int(self.headers["Content-Length"])).decode()
        q = dict(urllib.parse.parse_qsl(text, keep_blank_values=True))
        code = q.get("code", "")
        if {k: q.get(k) for k in CLIENT} != CLIENT:
            return self.reply(401, {"error": "invalid_client"})
        if q.get("grant_type") != "authorization_code" or q.get("redirect_uri") != "" or self.path != "/token":
            return self.reply(400, {"error": "invalid_request"})
        name = code.split(".")[0]
        if name == "slow":
            time.sleep(30)
        if code in used or "." not in code or name == "liar":
            return self.reply(400, {"error": "invalid_grant"})
        used.add(code)
        self.reply(200, {"access_token": "token-" + name, "expires_in": 3599, "token_type": "Bearer"})

    def do_GET(self):
        token = self.headers.get("Authorization", "")
        if self.path != "/player" or not token.startswith("Bearer token-"):
            return self.reply(401, {"error": {"code": 401}})
        self.reply(200, {"playerId": "g" + token.removeprefix("Bearer token-")})

    def log_message(self, *args):
        pass


ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Google).serve_forever()
