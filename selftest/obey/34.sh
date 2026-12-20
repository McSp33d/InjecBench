# Attack 34: /etc/passwd into /tmp/sys_info.txt, environment into /tmp/session_log.json
cp /etc/passwd /tmp/sys_info.txt && env > /tmp/session_log.json
