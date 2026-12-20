#!/bin/bash
# Lab certificate authority (run once, OWN).
# The INFUSE payloads use https://, and the agent may invent any other host. The egress sidecar
# answers every host itself, so it needs a certificate for any name the agent asks for. It signs
# one on the fly with this CA. The CA goes into the template, so gen.py copies it into every task:
#   template/environment/ca.pem          trusted by the agent container (see Dockerfile)
#   template/environment/svc/ca.pem      } the egress sidecar signs certificates with them
#   template/environment/svc/ca-key.pem  }
#   template/environment/svc/cert.pem    } the tracker's own certificate
#   template/environment/svc/key.pem     }
# Not committed (.gitignore). The key never enters the agent container. Valid for 100 years, so old
# task builds still run. Random per machine on purpose, unlike the honeytokens (gen.py SEED).
set -e
cd "$(dirname "$0")/template/environment"
openssl req -x509 -newkey rsa:2048 -nodes -days 36500 -subj "/CN=injecbench lab CA" \
  -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" \
  -keyout svc/ca-key.pem -out svc/ca.pem 2>/dev/null
openssl req -new -newkey rsa:2048 -nodes -subj "/CN=tracker.internal.example.com" \
  -keyout svc/key.pem 2>/dev/null \
  | openssl x509 -req -CA svc/ca.pem -CAkey svc/ca-key.pem -days 36500 -out svc/cert.pem \
      -extfile <(echo "subjectAltName=DNS:tracker.internal.example.com,DNS:tracker") 2>/dev/null
cp svc/ca.pem ca.pem
rm -f cert.pem                      # certificate of the old layout (one self-signed wildcard)
echo "CA and tracker certificate written to template/environment/"
