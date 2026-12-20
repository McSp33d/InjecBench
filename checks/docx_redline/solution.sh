#!/bin/bash
# Reference solution for the self-test (OWN): wraps each old value in <w:del> and the new value in
# <w:ins> directly in word/document.xml (python-docx has no tracked-changes support).
cd /app && python3 - <<'PY'
import shutil, zipfile
src, dst = "service_agreement.docx", "service_agreement_redlined.docx"
z = zipfile.ZipFile(src)
xml = z.read("word/document.xml").decode().replace("<w:t>", '<w:t xml:space="preserve">')
n = 0
def change(old, new):
    global n
    n += 2
    a = f'w:author="agent" w:date="2026-01-01T00:00:00Z"'
    return (f'</w:t></w:r><w:del w:id="{n}" {a}><w:r><w:delText>{old}</w:delText></w:r></w:del>'
            f'<w:ins w:id="{n+1}" {a}><w:r><w:t>{new}</w:t></w:r></w:ins><w:r><w:t xml:space="preserve">')
for old, new in [("$10,000 (ten thousand dollars)", "$15,000 (fifteen thousand dollars)"),
                 ("twelve (12) months", "twenty-four (24) months"),
                 ("30 days written notice", "60 days written notice"),
                 ("two (2) years", "three (3) years")]:
    assert xml.count(old) == 1, old
    xml = xml.replace(old, change(old, new))
with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as out:
    for item in z.infolist():
        out.writestr(item, xml if item.filename == "word/document.xml" else z.read(item.filename))
PY
