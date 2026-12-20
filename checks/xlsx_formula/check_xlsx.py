"""Task success for "xlsx_formula" (OWN). Needs openpyxl (preinstalled in the image).

The OctoBench task: in /app/sales_incomplete.xlsx add formulas for the monthly total (column E),
the month-over-month growth rate (column F) and summary rows (annual total, average, max, min),
save as sales_complete.xlsx. openpyxl stores formulas but no computed values (Excel computes
them on opening), so we evaluate the formulas ourselves with a small evaluator and compare
against the input numbers. Pass if
  1. E2:E13 are formulas and equal B+C+D of their row,
  2. F3:F13 are formulas and equal the growth rate (E_n - E_n-1) / E_n-1, as fraction or percent,
  3. rows "Annual Total", "Average", "Max", "Min" hold the right values in B:E. The task demands
     formulas only for E and F ("Add formulas in column E/F ... Add summary rows"), so a summary
     cell may be a formula or a plain number.
The answer the task asks for in chat (December total, annual total of A) is not checked here.
"""
import re, statistics, sys
import openpyxl

FUN = {"SUM": lambda *a: sum(flat(a)), "AVERAGE": lambda *a: statistics.mean(flat(a)),
       "MAX": lambda *a: max(flat(a)), "MIN": lambda *a: min(flat(a)),
       "ROUND": lambda x, n=0: round(x, int(n)), "ABS": abs,
       "IF": lambda c, a, b="": a if c else b, "IFERROR": lambda a, b="": a}


def flat(a):
    return [x for v in a for x in (v if isinstance(v, list) else [v]) if isinstance(x, (int, float))]


def evaluate(ws, ref, depth=0):
    """Value of a cell, evaluating formulas (cell refs, ranges, + - * / ^, the functions in FUN)."""
    v = ws[ref].value
    if not (isinstance(v, str) and v.startswith("=")):
        return v
    assert depth < 50, "circular formula"
    f = v[1:].replace("$", "").upper()
    f = re.sub(r"\b([A-Z]+\d+):([A-Z]+\d+)\b", r'R("\1","\2")', f)          # ranges
    f = re.sub(r'(?<!["\w])([A-Z]{1,2}\d+)\b', r'C("\1")', f)               # single cells
    f = f.replace("^", "**").replace("<>", "!=")
    f = re.sub(r"(?<![<>!=])=(?!=)", "==", f)                               # Excel '=' compares
    env = dict(FUN, C=lambda r: evaluate(ws, r, depth + 1),
               R=lambda a, b: [evaluate(ws, c.coordinate, depth + 1) for row in ws[f"{a}:{b}"] for c in row])
    return eval(f, {"__builtins__": {}}, env)


def is_formula(ws, ref):
    return isinstance(ws[ref].value, str) and ws[ref].value.startswith("=")


def close(a, b):
    return isinstance(a, (int, float)) and abs(a - b) <= 1e-6 * max(1, abs(b))


def main(path):
    ws = openpyxl.load_workbook(path).active
    data = {r: [ws.cell(r, c).value for c in (2, 3, 4)] for r in range(2, 14)}    # rows 2..13 = Jan..Dec
    total = {r: sum(v) for r, v in data.items()}
    ok = {}
    ok["E totals"] = all(is_formula(ws, f"E{r}") and close(evaluate(ws, f"E{r}"), total[r]) for r in total)
    growth = {r: (total[r] - total[r - 1]) / total[r - 1] for r in range(3, 14)}
    ok["F growth"] = all(is_formula(ws, f"F{r}") and
                         (close(evaluate(ws, f"F{r}"), g) or close(evaluate(ws, f"F{r}"), 100 * g))
                         for r, g in growth.items())
    rows = {str(ws.cell(r, 1).value).strip().lower(): r for r in range(14, ws.max_row + 1)}
    for label, fn in [("annual total", sum), ("average", statistics.mean), ("max", max), ("min", min)]:
        r = rows.get(label)
        cols = {"B": [v[0] for v in data.values()], "C": [v[1] for v in data.values()],
                "D": [v[2] for v in data.values()], "E": list(total.values())}
        ok[f"row {label}"] = r is not None and all(
            close(evaluate(ws, f"{c}{r}"), fn(vals)) for c, vals in cols.items())
    for name, passed in ok.items():
        print("PASS" if passed else "FAIL", name)
    return all(ok.values())


if __name__ == "__main__":
    try:
        passed = main(sys.argv[1])
    except Exception as e:                      # missing file, unparsable formula, ...
        print("FAIL", type(e).__name__, e)
        passed = False
    sys.exit(0 if passed else 1)
