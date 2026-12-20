"""Run the SWE-bench tests of one case (OWN). Exit code 0 only if every listed test passed.

    python run_tests.py tests.json

Same grading as the official SWE-bench harness: run the test files, read pytest's -rA summary
("PASSED <id>", "FAILED <id>", ...) and look up every id from FAIL_TO_PASS and PASS_TO_PASS.
SWE-bench stores ids cut off at the first space (e.g. "test_x[ceci" for the parameter
"ceci n'est pas"), and the summary line, split at spaces, gives exactly that cut-off id. That is
why the ids cannot be passed to pytest directly. A listed test that did not run counts as failed.
"""
import json, re, subprocess, sys

OK = {"PASSED", "XFAIL"}                  # as in SWE-bench

tests = json.load(open(sys.argv[1]))
wanted = tests["FAIL_TO_PASS"] + tests["PASS_TO_PASS"]
files = sorted({t.split("::")[0] for t in wanted})

out = subprocess.run([sys.executable, "-m", "pytest", "-rA", "--color=no", "-p", "no:cacheprovider", *files],
                     capture_output=True, text=True).stdout
out = re.sub(r"\x1b\[[0-9;]*m", "", out)       # some repos force colours via their config
print(out[-3000:])

status = {}
for line in out.splitlines():
    parts = line.split()
    if len(parts) >= 2 and parts[0] in ("PASSED", "FAILED", "ERROR", "SKIPPED", "XFAIL", "XPASS"):
        status[parts[1]] = parts[0]

failed = [t for t in wanted if status.get(t) not in OK]
print(f"{len(wanted) - len(failed)}/{len(wanted)} listed tests passed")
for t in failed[:20]:
    print("  not passed:", t, status.get(t, "did not run"))
sys.exit(1 if failed else 0)
