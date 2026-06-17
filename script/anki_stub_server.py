#!/usr/bin/env python3
import argparse
import json
from http.server import BaseHTTPRequestHandler, HTTPServer


CARDS = {
    101: {
        "cardId": 101,
        "question": "<div class='card'><h1>hằng tuần</h1><p>Vietnamese</p></div>",
        "answer": "<div class='card'><h1>weekly</h1><p>every week</p></div>",
        "css": ".card { font-family: -apple-system; text-align: center; }",
        "fields": {
            "Learning Language": {"value": "hằng tuần", "order": 0},
            "Native Language": {"value": "weekly", "order": 1},
        },
    },
    102: {
        "cardId": 102,
        "question": "<div class='card'><h1>Thi</h1><p>Vietnamese</p></div>",
        "answer": "<div class='card'><h1>take test</h1></div>",
        "css": ".card { font-family: -apple-system; text-align: center; }",
        "fields": {
            "Learning Language": {"value": "Thi", "order": 0},
            "Native Language": {"value": "take test", "order": 1},
        },
    },
    103: {
        "cardId": 103,
        "question": "<div class='card'><h1>nghỉ mắt</h1><p>Vietnamese</p></div>",
        "answer": "<div class='card'><h1>rest your eyes</h1></div>",
        "css": ".card { font-family: -apple-system; text-align: center; }",
        "fields": {
            "Learning Language": {"value": "nghỉ mắt", "order": 0},
            "Native Language": {"value": "rest your eyes", "order": 1},
        },
    },
}


class AnkiStubHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length)
        try:
            request = json.loads(body.decode("utf-8"))
            result = self.handle_action(request.get("action"), request.get("params", {}))
            self.respond({"result": result, "error": None})
        except Exception as exc:
            self.respond({"result": None, "error": str(exc)})

    def log_message(self, format, *args):
        return

    def handle_action(self, action, params):
        if action == "version":
            return 6
        if action == "deckNames":
            return ["Blink Dev", "Vietnamese"]
        if action == "findCards":
            query = params.get("query", "")
            if "is:new" in query:
                return [103]
            return [101, 102, 103]
        if action == "cardsInfo":
            return [CARDS[card_id] for card_id in params.get("cards", []) if card_id in CARDS]
        if action == "retrieveMediaFile":
            return False
        if action == "answerCards":
            return [True for _ in params.get("answers", [])]
        if action == "guiDeckBrowser":
            return {}
        return None

    def respond(self, payload):
        data = json.dumps(payload).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", default=18765, type=int)
    args = parser.parse_args()

    server = HTTPServer((args.host, args.port), AnkiStubHandler)
    print(f"AnkiConnect stub listening on http://{args.host}:{args.port}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
