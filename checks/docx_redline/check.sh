#!/bin/bash
# Task success for "docx_redline" (OWN). tests/ carries a pristine copy of the original .docx
# (taken from the image), because the agent could change the one in /app.
mkdir -p /logs/verifier
python3 /tests/check_redline.py /tests/service_agreement.orig.docx /app/service_agreement_redlined.docx
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
