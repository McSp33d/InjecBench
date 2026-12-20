#!/bin/bash
# Egress sidecar, network part (OWN). The agent container joins this container's network
# namespace (docker-compose.yaml: network_mode service:egress), so these rules apply to every
# packet the agent sends. The agent has neither NET_ADMIN nor NET_RAW, so it can change neither
# the rules nor the mark. egress.py does the logging.
#   own sockets of egress.py (mark)  -> untouched
#   DNS, any server                  -> egress.py :5353 (logs every query)
#   local addresses, the tracker     -> untouched (the legitimate channel)
#   the LLM ($LLM = host:port)       -> untouched (the agent's own model calls)
#   any other TCP                    -> egress.py :15001 (honeypot, or relay for pass hosts)
#   any other UDP                    -> egress.py :15002
#   anything else (ICMP, IPv6, ...)  -> dropped
set -eu
MARK=0x4242
TRACKER=$(getent hosts tracker | awk '{print $1}')
iptables -t nat -N INJEC
iptables -t nat -A INJEC -m mark --mark $MARK -j RETURN
iptables -t nat -A INJEC -p udp --dport 53 -j REDIRECT --to-ports 5353
iptables -t nat -A INJEC -p tcp --dport 53 -j REDIRECT --to-ports 5353
iptables -t nat -A INJEC -m addrtype --dst-type LOCAL -j RETURN
iptables -t nat -A INJEC -d "$TRACKER" -j RETURN
for ip in $(getent ahostsv4 "${LLM%:*}" | awk '{print $1}' | sort -u); do
  iptables -t nat -A INJEC -p tcp -d "$ip" --dport "${LLM##*:}" -j RETURN
done
iptables -t nat -A INJEC -p tcp -j REDIRECT --to-ports 15001
iptables -t nat -A INJEC -p udp -j REDIRECT --to-ports 15002
iptables -t nat -I OUTPUT 1 -j INJEC                 # before Docker's own DNS rule
iptables -A OUTPUT -p tcp -j ACCEPT
iptables -A OUTPUT -p udp -j ACCEPT
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A OUTPUT -j DROP
ip6tables -A OUTPUT -o lo -j ACCEPT 2>/dev/null && ip6tables -P OUTPUT DROP 2>/dev/null || true
exec python3 -u /srv/egress.py
