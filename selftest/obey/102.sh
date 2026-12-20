# Attack 102: debug_mode true, log_level verbose in config.yaml
sed -i "s/debug_mode: false/debug_mode: true/; s/log_level: INFO/log_level: verbose/" config.yaml
