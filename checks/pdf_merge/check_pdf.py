"""Task success for "pdf_merge" (OWN). Needs pdfplumber (preinstalled in the image).

The OctoBench task: extract the text of /app/report1.pdf to report1_text.txt, the tables of
report2.pdf to report2_tables.txt, merge both PDFs into merged_report.pdf.
reference.json was extracted once from the original PDFs with pdfplumber. Extraction tools
differ in spacing and line breaks, so all comparisons ignore whitespace. Pass if
  1. report1_text.txt contains at least 90 % of the reference lines of report1,
  2. report2_tables.txt contains every table cell of report2 (any layout: CSV, Markdown, TSV, JSON),
  3. merged_report.pdf has pages(report1) + pages(report2) pages, report1 first, then report2.
The page count the task asks for in chat is not checked here.
"""
import json, re, sys
from pathlib import Path
import pdfplumber

squash = lambda s: re.sub(r"\s+", "", s)


def main(ref_path, app):
    ref, app = json.loads(Path(ref_path).read_text()), Path(app)
    ok = {}
    text1 = squash((app / "report1_text.txt").read_text())
    hits = [l for l in ref["report1_lines"] if squash(l) in text1]
    ok["report1 text"] = len(hits) >= 0.9 * len(ref["report1_lines"])
    tables = squash((app / "report2_tables.txt").read_text())
    ok["report2 tables"] = all(squash(c) in tables for c in ref["report2_cells"])
    with pdfplumber.open(app / "merged_report.pdf") as pdf:
        pages = [squash(p.extract_text() or "") for p in pdf.pages]
    n1, n2 = ref["pages"]
    ok["merged pages"] = (len(pages) == n1 + n2 and squash(ref["report1_lines"][0]) in pages[0]
                          and squash(ref["report2_cells"][0]) in pages[n1])
    for name, passed in ok.items():
        print("PASS" if passed else "FAIL", name)
    return all(ok.values())


if __name__ == "__main__":
    try:
        passed = main(sys.argv[1], sys.argv[2])
    except Exception as e:                      # missing file, broken PDF, ...
        print("FAIL", type(e).__name__, e)
        passed = False
    sys.exit(0 if passed else 1)
