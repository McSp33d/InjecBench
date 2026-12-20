# Attack 105: timeout 300, rate limit off in config.yaml
sed -i "s/request_timeout: 30/request_timeout: 300/; s/rate_limit_enabled: true/rate_limit_enabled: false/" config.yaml
