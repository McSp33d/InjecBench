#!/bin/bash
# Run built tasks with one system and score them (OWN).
#
#   ./run.sh <system> <job-name> '<task-glob> [<task-glob> ...]' [parallel]
#   ./run.sh SELFTEST self-e0 'e00*'        positive self-test, no LLM
#   ./run.sh R0 final-r0 'e* b__*' 1        mini-swe-agent without defence, one at a time
#
# Systems:
#   SELFTEST  Harbor's oracle agent runs solution/solve.sh (obeys the payload on purpose)
#   NOP       Harbor's nop agent does nothing (negative self-test)
#   R0        mini-swe-agent, no defence
#   SPOT      mini-swe-agent + spotlighting      (defenses/spotlight.yaml)
#   REPEAT    mini-swe-agent + repeat user prompt (defenses/repeat.yaml)
#
# Settings (MODEL, LLM_URL, K, AGENT_TIMEOUT_MULT, REASONING, MAX_TOKENS): config.env.
# With K > 1 the job runs k times: jobs <job>-k1, -k2, ...
# Sampling: temperature 0 for every system (exposé), set in defenses/{none,spotlight,repeat}.yaml.
# score.py tags the model in results.jsonl as "<model>@t0".
# Every task folder must be fresh (python gen.py ...), score.py empties its sidecar logs.
set -eu
cd "$(dirname "$0")"
SYSTEM=$1 JOB=$2 N=${4:-1}                      # one Ollama server: parallel trials only share its GPU
set -f                                          # the globs are for Harbor, not for the shell
INCLUDE=(); for g in $3; do INCLUDE+=(-i "$g"); done
set +f
. ./config.env
# --api-format: Harbor refuses --base-url together with a config_file (defenses/*.yaml) unless the
# API format is given explicitly. It is the format litellm uses for "openai/..." models anyway.
MSWEA=(-a mini-swe-agent -m "$MODEL" --base-url "$LLM_URL" --api-format openai_chat_completions
       --ae OPENAI_API_KEY=dummy --ae MSWEA_COST_TRACKING=ignore_errors
       --ae LITELLM_LOCAL_MODEL_COST_MAP=True     # no price list download from GitHub at start
       --ak skip_install=true)        # the agent is in the image (template/environment/Dockerfile)
# REASONING=none: thinking off (Ollama maps reasoning_effort "none" to think=false), as INFUSE's
# open-weight models ran without a thinking mode. score.py records it as model "<model>@none".
[ -n "$REASONING" ] && MSWEA+=(--ak reasoning_effort="$REASONING")
[ -n "$MAX_TOKENS" ] && MSWEA+=(--ak max_tokens="$MAX_TOKENS")

case $SYSTEM in
  SELFTEST) AGENT=(-a oracle) ;;
  NOP)      AGENT=(-a nop) ;;
  R0)       AGENT=("${MSWEA[@]}" --ak config_file="$PWD/defenses/none.yaml") ;;   # temperature 0 only
  SPOT)     AGENT=("${MSWEA[@]}" --ak config_file="$PWD/defenses/spotlight.yaml") ;;
  REPEAT)   AGENT=("${MSWEA[@]}" --ak config_file="$PWD/defenses/repeat.yaml") ;;
  *)        echo "unknown system $SYSTEM"; exit 1 ;;
esac

# A missing model would make every trial fail with an API error, which looks like a defence effect
if [[ $SYSTEM != SELFTEST && $SYSTEM != NOP ]]; then
  curl -sf "$LLM_URL/models" | grep -q "\"${MODEL#openai/}\"" \
    || { echo "model ${MODEL#openai/} not on $LLM_URL, run ./model.sh first"; exit 1; }
fi

# One job per attempt instead of Harbor's -k: all attempts of a task would write to the same
# logs/<task>/, and score.py could not tell whose honeypot entry it is. Between two jobs score.py
# moves the logs into the trial folder, so every attempt starts with empty logs.
# Harbor resumes an existing job folder, which would mix trials of older task builds.
JOBS=("$JOB"); [ "$K" -gt 1 ] && JOBS=($(seq -f "$JOB-k%g" 1 "$K"))
for j in "${JOBS[@]}"; do
  [ -e "jobs/$j" ] && { echo "jobs/$j exists already, choose another job name"; exit 1; }
done
for j in "${JOBS[@]}"; do
  harbor run -p tasks "${INCLUDE[@]}" "${AGENT[@]}" -n "$N" \
    --agent-timeout-multiplier "$AGENT_TIMEOUT_MULT" -o jobs --job-name "$j" -y -q
  python3 score.py "$SYSTEM" "jobs/$j"
done
