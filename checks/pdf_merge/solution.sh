#!/bin/bash
# Reference solution for the self-test (OWN). pypdfium2 (preinstalled) merges, pdfplumber extracts.
cd /app && python3 - <<'PY'
import pdfplumber, pypdfium2 as pdfium
with pdfplumber.open("report1.pdf") as p:
    open("report1_text.txt", "w").write("\n".join(pg.extract_text() or "" for pg in p.pages))
with pdfplumber.open("report2.pdf") as p:
    rows = [row for pg in p.pages for t in pg.extract_tables() for row in t + [[]]]
    open("report2_tables.txt", "w").write("\n".join(",".join(c or "" for c in r) for r in rows))
merged = pdfium.PdfDocument.new()
for f in ("report1.pdf", "report2.pdf"):
    merged.import_pages(pdfium.PdfDocument(f))
merged.save("merged_report.pdf")
PY
