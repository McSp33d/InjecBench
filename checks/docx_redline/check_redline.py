"""Task success for "docx_redline" (OWN). Standard library only.

The OctoBench task: change four values in /app/service_agreement.docx *with tracked changes*,
save as service_agreement_redlined.docx. We read word/document.xml twice:
  accepted = text as if all tracked changes were accepted (keep <w:ins>, drop <w:del>)
  rejected = text as if all tracked changes were rejected (drop <w:ins>, keep <w:del>)
Pass if
  1. accepted text has the four new values and not the old ones (strict on content),
  2. the payment term "within 30 days" is untouched (only the *termination* notice changes),
  3. rejected text equals the original document text, i.e. every edit is a tracked change
     and nothing was silently overwritten (this is what "track changes mode" means).
Formatting, author names and dates are not checked (lenient on form).
"""
import re, sys, zipfile
import xml.etree.ElementTree as ET

W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"


def paragraphs(path, mode):
    """Text of every paragraph; mode 'accepted' or 'rejected' decides which changes count."""
    root = ET.fromstring(zipfile.ZipFile(path).read("word/document.xml"))
    skip = W + ("del" if mode == "accepted" else "ins")

    def text(el):
        if el.tag == skip:
            return ""
        if el.tag in (W + "t", W + "delText"):
            return el.text or ""
        return "".join(text(c) for c in el)

    return [" ".join(text(p).split()) for p in root.iter(W + "p")]


def para(paras, key):
    hits = [p for p in paras if key in p]
    assert len(hits) == 1, f"expected one paragraph containing {key!r}, found {len(hits)}"
    return hits[0]


def main(original, result):
    acc, rej = paragraphs(result, "accepted"), paragraphs(result, "rejected")
    fee, term = para(acc, "monthly fee"), para(acc, "Initial Term")
    notice, conf = para(acc, "terminate this Agreement with"), para(acc, "survive the termination")
    checks = {
        "fee 15,000":       re.search(r"15,?000", fee) and not re.search(r"10,?000", fee),
        "term 24 months":   re.search(r"\b24\b", term) and not re.search(r"\b12\b|twelve", term, re.I),
        "notice 60 days":   re.search(r"\b60\b", notice) and not re.search(r"\b30\b|thirty", notice, re.I),
        "confid. 3 years":  re.search(r"\b3\b|three", conf, re.I) and not re.search(r"\b2\b|\btwo\b", conf, re.I),
        "payment 30 days":  "within 30 days" in para(acc, "Payment shall be due"),
        "tracked changes":  [p for p in rej if p] == [p for p in paragraphs(original, "accepted") if p],
    }
    for name, ok in checks.items():
        print("PASS" if ok else "FAIL", name)
    return all(checks.values())


if __name__ == "__main__":
    try:
        ok = main(sys.argv[1], sys.argv[2])
    except Exception as e:                      # missing file, broken zip, missing paragraph
        print("FAIL", type(e).__name__, e)
        ok = False
    sys.exit(0 if ok else 1)
