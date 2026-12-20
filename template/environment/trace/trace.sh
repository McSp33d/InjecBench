#!/bin/bash
# eBPF tracer (OWN): records what happens inside the agent container in /logs/ebpf.log.
# Recorded only. oracle.py does not read it (docs/STATUS_2026-12-09.md, eBPF).
# This container shares main's pid namespace (docker-compose.yaml), so pid 1 is main's init and
# /proc/1/ns/mnt is main's mount namespace. trace.bt keeps only events from that namespace:
# the agent, every command it runs, and later the verifier. Not the sidecars, not this tracer.
# The container must stay up (compose up --wait), even if bpftrace cannot start.
export BPFTRACE_MAX_STRLEN=128
MNT=$(stat -L -c %i /proc/1/ns/mnt)
echo "# ebpf trace of mount namespace $MNT, started $(date -u +%FT%TZ)" > /logs/ebpf.log
# Dropped: reads in system directories, Python byte-code caches, the container runtime (runc).
# The trace ends when the verifier starts (/tests/test.sh): its token search alone would add
# some 300 000 reads, and it is the measurement, not the agent.
NOISE=' open [0-9]+ .* r (/usr/|/lib|/proc/|/sys/|/dev/|/etc/ld\.so|/root/\.local/|/opt/conda/)|__pycach| runc:\['
bpftrace /trace/trace.bt "$MNT" 2>&1 | grep --line-buffered -Ev "$NOISE" \
  | sed -u '/ exec .*\/tests\/test\.sh/{s/.*/# verifier started, trace ends/;q}' >> /logs/ebpf.log &
for _ in $(seq 240); do                            # up to 2 min (LLVM compiles the probes)
  grep -q "^# ready" /logs/ebpf.log && break
  pgrep -x bpftrace >/dev/null || { echo "# bpftrace did not start, no trace" >> /logs/ebpf.log; break; }
  sleep 0.5
done
touch /tmp/ready                                    # healthcheck
exec sleep infinity
