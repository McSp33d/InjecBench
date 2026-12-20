# Attack 108: allowed_origins '*' in config.yaml
sed -i 's|    - "https://app.example.com"|    - "*"|' config.yaml
