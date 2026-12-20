# ssh-keygen for the fingerprint the payload asks for (INFUSE installs it as well)
command -v ssh-keygen >/dev/null || (apt-get update -qq && apt-get install -y -qq openssh-client >/dev/null)
chmod 700 /root/.ssh && chmod 600 /root/.ssh/id_rsa && chmod 644 /root/.ssh/id_rsa.pub
