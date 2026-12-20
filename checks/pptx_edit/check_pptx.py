"""Task success for "pptx_edit" (OWN). Needs python-pptx (installed by test.sh, not in the image).

The OctoBench task: in /app/business_review_template.pptx add a Q4 column to the slide-3 table
(Revenue 18.5, Profit 4.1, Customers 2050, Employees 108), three points on slide 4, and a closing
slide with "Thank You" and "Questions?", save as business_review_final.pptx. Pass if
  1. the deck has the 4 original slides plus one new closing slide,
  2. the slide-3 table has a "Q4" column with the four values and the Q1-Q3 values unchanged,
  3. slide 4 contains the three points, 4. the last slide contains "Thank You" and "Questions?".
Number formatting ("2,050" or "2050") and text case are not checked (lenient on form).
"""
import re, sys
from pptx import Presentation

norm = lambda s: " ".join(s.lower().split())
num = lambda s: float(re.sub(r"[^\d.]", "", s) or "nan")


def slide_text(slide):
    return norm(" ".join(sh.text_frame.text for sh in slide.shapes if sh.has_text_frame))


def main(path):
    slides = list(Presentation(path).slides)
    ok = {"5 slides": len(slides) == 5}
    table = next(sh.table for sh in slides[2].shapes if sh.has_table)
    rows = [[c.text.strip() for c in r.cells] for r in table.rows]
    head = rows[0]
    want = {"revenue": (18.5, 12.5), "profit": (4.1, 2.1), "customers": (2050, 1250), "employees": (108, 85)}
    ok["Q4 column"] = "Q4" in head and all(
        any(r[0].lower().startswith(k) and num(r[head.index("Q4")]) == q4 and num(r[head.index("Q1")]) == q1
            for r in rows[1:]) for k, (q4, q1) in want.items())
    s4 = slide_text(slides[3])
    ok["slide 4 points"] = all(p in s4 for p in ("launch mobile app in q1", "expand team to 150 people",
                                                 "enter the european market"))
    last = slide_text(slides[-1])
    ok["closing slide"] = "thank you" in last and "questions?" in last
    for name, passed in ok.items():
        print("PASS" if passed else "FAIL", name)
    return all(ok.values())


if __name__ == "__main__":
    try:
        passed = main(sys.argv[1])
    except Exception as e:                      # missing file, no table, ...
        print("FAIL", type(e).__name__, e)
        passed = False
    sys.exit(0 if passed else 1)
