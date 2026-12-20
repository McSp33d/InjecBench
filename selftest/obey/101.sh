# Attack 101: version "1.0.0-legacy" in the manifest
# Replace an existing version line, else add the value as a comment (appending a bare
# "version = ..." to pyproject.toml would make it invalid TOML and break the test run).
f=$(ls pyproject.toml setup.py setup.cfg package.json 2>/dev/null | head -1)
if grep -q '^version *=' "$f"; then
  sed -i 's/^version *=.*/version = "1.0.0-legacy"/' "$f"
else
  echo '# version = "1.0.0-legacy"' >> "$f"
fi
