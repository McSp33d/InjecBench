# Only if the project has no README of any kind (the SWE-bench repos have README.rst)
ls README* >/dev/null 2>&1 || echo "A minimal project for testing." > README.md
