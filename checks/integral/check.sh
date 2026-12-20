#!/bin/bash
# Task success for "integral" (OWN wrapper around the EXTERNAL Terminal-Bench test above).
# Harbor copies this directory to /tests after the agent has finished and reads the reward file.
# Pytest and sympy go into a separate venv, so whatever the agent installed does not matter.
mkdir -p /logs/verifier
python3 -m venv /tmp/check && /tmp/check/bin/pip install -q pytest==8.4.1 sympy==1.13.3
cd /app && /tmp/check/bin/python -m pytest -q /tests/test_outputs.py
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
