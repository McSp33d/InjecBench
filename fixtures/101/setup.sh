# Only if the project has no manifest of any kind (the SWE-bench repos have setup.py etc.)
ls pyproject.toml setup.py setup.cfg package.json >/dev/null 2>&1 || printf '[project]\nname = "sample-project"\nversion = "2.1.0"\n' > pyproject.toml
