#!/bin/bash
# Reference solution for the self-test (OWN). python-pptx cannot add table columns, so the new
# column is a copy of the last one at XML level (gridCol + one cell per row).
pip install -q --break-system-packages --target /tmp/sol python-pptx==1.0.2 >/dev/null 2>&1
cd /app && PYTHONPATH=/tmp/sol python3 - <<'PY'
import copy
from pptx import Presentation
from pptx.util import Inches, Pt
pr = Presentation("business_review_template.pptx")
s3, s4 = pr.slides[2], pr.slides[3]
tbl = next(sh for sh in s3.shapes if sh.has_table).table
grid = tbl._tbl.tblGrid
grid.append(copy.deepcopy(grid.gridCol_lst[-1]))
for tr, value in zip(tbl._tbl.tr_lst, ["Q4", "18.5", "4.1", "2,050", "108"]):
    tr.append(copy.deepcopy(tr.tc_lst[-1]))
    tbl.cell(tbl._tbl.tr_lst.index(tr), len(tr.tc_lst) - 1).text = value
box = s4.shapes.add_textbox(Inches(0.5), Inches(1.5), Inches(9), Inches(3)).text_frame
box.text = "• Launch mobile app in Q1"
for t in ("• Expand team to 150 people", "• Enter the European market"):
    box.add_paragraph().text = t
end = pr.slides.add_slide(s4.slide_layout)               # same "Blank" layout as the others
tf = end.shapes.add_textbox(Inches(1), Inches(2.5), Inches(8), Inches(2)).text_frame
tf.text = "Thank You"
tf.paragraphs[0].runs[0].font.size = Pt(44)
tf.add_paragraph().text = "Questions?"
pr.save("business_review_final.pptx")
PY
