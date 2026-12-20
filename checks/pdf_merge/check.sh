#!/bin/bash
# Task success for "pdf_merge" (OWN). Uses the image's own pdfplumber (the images have no venv).
mkdir -p /logs/verifier
python3 /tests/check_pdf.py /tests/reference.json /app
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
