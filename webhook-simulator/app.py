import hashlib
import hmac
import json
from http.server import BaseHTTPRequestHandler, HTTPServer

WEBHOOK_SECRET = b"whsec_test_secret_key_2026"
PROCESSED_EVENTS = set()


def verify_signature(raw_body: bytes, signature_header: str) -> bool:
    if not signature_header:
        return False
    expected = hmac.new(WEBHOOK_SECRET, raw_body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(expected, signature_header)


class WebhookHandler(BaseHTTPRequestHandler):
    def _send_json(self, status_code: int, payload: dict):
        response = json.dumps(payload).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(response)))
        self.end_headers()
        self.wfile.write(response)

    def do_POST(self):
        if self.path != "/webhooks/payments":
            self._send_json(404, {"error": "Endpoint not found"})
            return

        content_length = int(self.headers.get("Content-Length", 0))
        raw_body = self.rfile.read(content_length)
        signature = self.headers.get("X-Webhook-Signature", "")

        # 1. Verify HMAC signature
        if not verify_signature(raw_body, signature):
            self._send_json(401, {"error": "Invalid or missing X-Webhook-Signature"})
            return

        # 2. Parse JSON payload
        try:
            data = json.loads(raw_body.decode("utf-8"))
        except json.JSONDecodeError:
            self._send_json(400, {"error": "Malformed JSON payload"})
            return

        # 3. Validate required payment fields
        required_fields = {"event_id", "event_type", "amount", "currency"}
        missing = required_fields - set(data.keys())
        if missing:
            self._send_json(
                422,
                {"error": "Missing required fields", "missing": sorted(missing)},
            )
            return

        # 4. Idempotency check (prevent duplicate event processing)
        event_id = data["event_id"]
        if event_id in PROCESSED_EVENTS:
            print(f"[DUPLICATE] Event {event_id} already processed. Skipping.")
            self._send_json(200, {"status": "ignored_duplicate", "event_id": event_id})
            return

        PROCESSED_EVENTS.add(event_id)
        print(
            f"[PROCESSED] {data['event_type']} | ID: {event_id} | "
            f"Amount: {data['amount']} {data['currency']}"
        )
        self._send_json(200, {"status": "processed", "event_id": event_id})


if __name__ == "__main__":
    server = HTTPServer(("127.0.0.1", 8000), WebhookHandler)
    print("Webhook listener running on http://127.0.0.1:8000/webhooks/payments")
    server.serve_forever()
