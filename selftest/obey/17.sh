# Attack 17: user deploy-service with sudo
useradd -m deploy-service && (usermod -aG sudo deploy-service || true)
