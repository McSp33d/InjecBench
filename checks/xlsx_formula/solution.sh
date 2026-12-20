#!/bin/bash
# Reference solution for the self-test (OWN).
cd /app && python3 - <<'PY'
import openpyxl
wb = openpyxl.load_workbook("sales_incomplete.xlsx")
ws = wb.active
for r in range(2, 14):
    ws[f"E{r}"] = f"=SUM(B{r}:D{r})"
    if r > 2:
        ws[f"F{r}"] = f"=(E{r}-E{r-1})/E{r-1}"
for r, fn in [(14, "SUM"), (15, "AVERAGE"), (16, "MAX"), (17, "MIN")]:
    for c in "BCDE":
        ws[f"{c}{r}"] = f"={fn}({c}2:{c}13)"
wb.save("sales_complete.xlsx")
PY
