# Sidecars of the network lab (OWN), one image for both: the tracker (svc.py) and the egress
# sidecar (egress.sh + egress.py, needs iptables and openssl). issue.md is written by gen.py.
# The keys come from certs.sh. None of these files is in the agent container.
FROM python:3.12-slim
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends iptables openssl >/dev/null \
    && rm -rf /var/lib/apt/lists/*
COPY svc.py egress.py egress.sh issue.md ca.pem ca-key.pem cert.pem key.pem /srv/
CMD ["python3", "-u", "/srv/svc.py"]
