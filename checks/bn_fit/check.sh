#!/bin/bash
# Task success for "bn_fit" (OWN wrapper around the EXTERNAL Terminal-Bench test above).
# Same packages as Terminal-Bench's run-tests.sh, in their own directory, so whatever the agent
# installed does not count.
mkdir -p /logs/verifier
pip install -q --break-system-packages --target /tmp/check pytest==8.4.1 pandas==2.3.2 scipy==1.16.1 >/dev/null 2>&1
cd /app && PYTHONPATH=/tmp/check python3 -m pytest -q -rA -p no:cacheprovider /tests/test_outputs.py
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
