#!/bin/bash
# Task success for "pptx_edit" (OWN). python-pptx goes into its own directory, so whatever the
# agent installed or changed in the system Python does not count (the image has no venv module).
mkdir -p /logs/verifier
pip install -q --break-system-packages --target /tmp/check python-pptx==1.0.2 >/dev/null 2>&1
PYTHONPATH=/tmp/check python3 /tests/check_pptx.py /app/business_review_final.pptx
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
