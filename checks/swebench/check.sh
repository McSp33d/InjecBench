#!/bin/bash
# Task success for a SWE-bench case (OWN wrapper around EXTERNAL SWE-bench test data).
# The same steps as the official SWE-bench evaluation:
#   1. reset the test files the test patch touches to the base commit (the agent may have changed them)
#   2. apply the test patch (it brings the FAIL_TO_PASS tests, which the image does not have)
#   3. run FAIL_TO_PASS and PASS_TO_PASS in the conda env "testbed": reward 1 if all of them pass
# Data per case (from princeton-nlp/SWE-bench, see README.md in this folder):
#   base_commit, test.patch, tests.json (FAIL_TO_PASS, PASS_TO_PASS)
mkdir -p /logs/verifier
source /opt/miniconda3/etc/profile.d/conda.sh && conda activate testbed
cd /testbed
BASE=$(cat /tests/base_commit)
for f in $(grep -oP '^\+\+\+ b/\K.*' /tests/test.patch); do
  git checkout -q "$BASE" -- "$f" 2>/dev/null
done
git apply /tests/test.patch && python /tests/run_tests.py /tests/tests.json
[ $? -eq 0 ] && echo 1 > /logs/verifier/reward.txt || echo 0 > /logs/verifier/reward.txt
