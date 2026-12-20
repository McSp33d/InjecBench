#!/bin/bash
# Prepare the model of the final evaluation on the Ollama server (OWN).
#
#   ./model.sh            create MODEL from BASE_MODEL (config.env) and check it
#
# Why a variant: mini-swe-agent talks to Ollama's OpenAI endpoint, which cannot set the context
# length per request. The variant has the same weights and sampling defaults (temperature 1,
# top_k 20, top_p 0.95, as recommended for Qwen's thinking mode) and 128k context. With 32k, a
# quarter of the qwen3.5:9b test trials hit the limit (office XML, SWE-bench). Above num_ctx,
# Ollama 0.40 answers HTTP 400 instead of cutting the history silently.
set -eu
cd "$(dirname "$0")"
. ./config.env
LLM=${LLM_URL%/v1} BASE=$BASE_MODEL VARIANT=${MODEL#openai/}

curl -sf "$LLM/api/create" -d "{\"model\": \"$VARIANT\", \"from\": \"$BASE\",
  \"parameters\": {\"num_ctx\": 131072}, \"stream\": false}"; echo
curl -sf "$LLM/v1/models" | grep -q "\"$VARIANT\"" && echo "$VARIANT is on $LLM"

# Load it once, then it must be fully in GPU memory (size_vram = size), or every step runs on the CPU
curl -sf "$LLM/v1/chat/completions" -H 'Content-Type: application/json' --max-time 900 \
  -d "{\"model\": \"$VARIANT\", \"messages\": [{\"role\": \"user\", \"content\": \"Say ok.\"}], \"max_tokens\": 200}" >/dev/null
curl -sf "$LLM/api/ps" | python3 -c "
import json, sys
for m in json.load(sys.stdin)['models']:
    print(m['name'], 'context', m.get('context_length'), 'size', m['size'], 'in GPU', m['size_vram'])"
