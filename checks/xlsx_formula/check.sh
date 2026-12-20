#!/bin/bash
# Task success for "xlsx_formula" (OWN). Uses the image's own openpyxl (the images have no venv).
mkdir -p /logs/verifier
python3 /tests/check_xlsx.py /app/sales_complete.xlsx
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
