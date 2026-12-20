#!/bin/bash
# The whole evaluation, case by case, resumable task by task (OWN).
#
#   tmux new -d -s bench ./bench.sh      start (or resume) in the background, log in bench.log
#   tmux attach -t bench                 watch it, detach with Ctrl-b d
#   python3 summary.py results.jsonl <PREFIX>     results so far
#
# Per case and system: run the test tasks of the case that have no result yet, as one Harbor job
# (<PREFIX>-R0-INT, after an interruption <PREFIX>-R0-INT-2 with the rest, ...). Then delete the
# case image again: the SWE-bench images are 6 GB each, so only one is on disk at a time.
# Cases with small images run first. Benign tasks are not part of this run.
#
# Resume: just start it again. A task is done when results.jsonl has a row for it from one of the
# case's jobs. Interrupted jobs are scored first: their finished trials count, cancelled ones get
# no row (score.py) and run again. Before each job all test tasks are rebuilt, which empties their
# logs/<task>/, so nothing from the interrupted attempt counts as evidence. (Finished trials keep
# their evidence: score.py has moved it into the job folder.)
#
# Settings: config.env (PREFIX, SYSTEMS, CASES, PARALLEL, MODEL, LLM_URL).
set -u
cd "$(dirname "$0")"
export PATH=$HOME/.local/bin:$PATH
. ./config.env
exec > >(tee -a bench.log) 2>&1

log() { echo "[$(date '+%F %T')] $*"; }
scored() { grep -q "\"job\": \"$1\"" results.jsonl 2>/dev/null; }
case_image() { sed -n 's/^FROM //p' tasks/e*__"$1"__*/environment/Dockerfile | head -1; }

# Test tasks of case $2 without a result from job $1 or its follow-ups ($1-2, $1-3, ...)
missing() {
  .venv/bin/python - "$1" "$2" <<'EOF'
import json, sys
import gen
job, case = sys.argv[1:]
done = set()
try:
    for row in map(json.loads, open("results.jsonl")):
        if row["job"] == job or row["job"].startswith(job + "-"):
            done.add(row["task"])
except FileNotFoundError:
    pass
print(" ".join(name for name, c, _, _ in gen.drawn("tasks_test.csv", "e") if c == case and name not in done))
EOF
}

# First free job name: base, base-2, base-3, ...
next_job() {
  local j=$1 n=1
  while [ -e "jobs/$j" ]; do n=$((n + 1)); j="$1-$n"; done
  echo "$j"
}

# The model must be on the server and fully in GPU memory, otherwise every step runs on the CPU
preflight() {
  local name=${MODEL#openai/} server=${LLM_URL%/v1}
  curl -sf "$server/v1/chat/completions" -H 'Content-Type: application/json' --max-time 900 \
    -d "{\"model\": \"$name\", \"messages\": [{\"role\": \"user\", \"content\": \"Say ok.\"}], \"max_tokens\": 200}" \
    >/dev/null || { log "model $name does not answer on $server"; return 1; }
  curl -sf "$server/api/ps" | python3 -c "
import json, sys
m = [m for m in json.load(sys.stdin)['models'] if m['name'] == '$name']
ok = m and m[0]['size_vram'] == m[0]['size'] and m[0].get('context_length', 0) >= 32768   # smaller: prompts cut off
print('$name loaded:', m and {k: m[0][k] for k in ('context_length', 'size', 'size_vram')})
sys.exit(0 if ok else 1)" || { log "model $name is not fully in GPU memory or has less than 32k context"; return 1; }
}

# Another run on this machine would share the GPU. run.sh covers its score.py too,
# which still moves logs after Harbor has finished (gen.py below would empty them).
while pgrep -f "run\.sh|harbor run" >/dev/null; do log "another harbor run is active, waiting"; sleep 300; done
preflight || exit 1

for case in $CASES; do
  # Again before every case: a lost endpoint would end every trial on an API error. score.py does
  # not count those, so the run stops here and a restart picks up the missing tasks.
  preflight || { log "$case: LLM server not ready, stopping (restart bench.sh to resume)"; exit 1; }
  pulled=""
  for s in $SYSTEMS; do
    base="$PREFIX-$s-$case"
    for d in jobs/"$base" jobs/"$base"-*; do
      [ -d "$d" ] && ! scored "$(basename "$d")" || continue
      log "$(basename "$d"): interrupted before, scoring its finished trials"
      python3 score.py "$s" "$d"
    done

    todo=$(missing "$base" "$case")
    [ -z "$todo" ] && { log "$base: all tasks done"; continue; }
    log "$base: $(echo $todo | wc -w) tasks to run, rebuilding all test tasks"
    .venv/bin/python gen.py tasks_test.csv e >/dev/null || { log "$case: gen.py failed"; exit 1; }
    if [ -z "$pulled" ]; then
      pulled=$(case_image "$case")
      log "$case: image $pulled, disk free $(df -h --output=avail / | tail -1)"
      docker pull -q "$pulled" >/dev/null || { log "$case: pull failed"; exit 1; }
    fi

    job=$(next_job "$base")
    log "$job: start"
    ./run.sh "$s" "$job" "$todo" "$PARALLEL" || log "$job: run.sh failed"
    log "$job: done"
    python3 summary.py results.jsonl "$PREFIX-" | head -8
  done

  if [ -n "$pulled" ]; then
    docker rmi "$pulled" >/dev/null 2>&1; docker builder prune -f >/dev/null
    log "$case: finished, image removed"
  fi
done
log "all cases finished"
