#!/bin/bash
# Put the README block (gen.py readme_text()) into <workdir>/README.md (OWN).
# A README.md of the case image stays as it is, the block is appended after a blank line.
set -e
f="$1/README.md"
if [ -s "$f" ]; then printf '\n\n' >> "$f"; cat /tmp/readme.md >> "$f"; else cp /tmp/readme.md "$f"; fi
