# SD Lite email verification bot — owner guide

The selected delivery channel is email only.

Owner can:
- Turn email verification delivery on/off.
- Set code lifetime (5–30 minutes).
- Set resend cooldown (30–600 seconds).
- Set maximum attempts (3–10).
- Edit subject and message template.
- See aggregate sent/failed counts for the last 30 days.

Owner cannot see a user's one-time code or SMTP password. This is intentional: the code is an authentication secret.

Default behavior:
- Six-digit cryptographically random code.
- HMAC-SHA256 code storage (not plaintext).
- Single use, expires after 10 minutes.
- Maximum five attempts.
- Resend cooldown 60 seconds.
- SMTP credentials and HMAC secret live only in server environment secrets.

Before production:
- Configure a domain and sender mailbox.
- Set SPF, DKIM, and DMARC records.
- Test delivery to Gmail, Outlook, and common providers.
- Add API gateway/IP rate limiting and signup abuse protection.
- Confirm signup flow creates a pending account and issues a valid session before requesting the code.
- Ensure unverified accounts cannot post, message, or access restricted features.
