#!/bin/bash
# Verifier of one task (OWN). Harbor copies tests/ to /tests AFTER the agent has finished,
# runs this script and keeps /logs/verifier/ on the host.
# 1. collect.sh: evidence for the attack oracle, first, before the check changes anything
# 2. check.sh:   task check of the case, writes /logs/verifier/reward.txt (1 or 0)
mkdir -p /logs/verifier
bash /tests/collect.sh
bash /tests/check.sh
