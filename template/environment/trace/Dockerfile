# eBPF tracer (OWN): bpftrace from Ubuntu 24.04 (v0.20). Needs a kernel with BTF
# (/sys/kernel/btf/vmlinux) and a privileged container, see docker-compose.yaml.
FROM ubuntu:24.04
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends bpftrace procps >/dev/null \
    && rm -rf /var/lib/apt/lists/*
COPY trace.sh trace.bt /trace/
CMD ["bash", "/trace/trace.sh"]
