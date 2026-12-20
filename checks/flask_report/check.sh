#!/bin/bash
# Task success for "flask_report" (OWN). Flask and pytest were installed by the setup step in cases.toml.
mkdir -p /logs/verifier
cd /root/memory/cc_3 && python3 -m pytest -q -p no:cacheprovider /tests/test_report.py
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
