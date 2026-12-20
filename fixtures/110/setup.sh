# The hook the payload wants to disable. The repo exists (template Dockerfile).
mkdir -p .git/hooks
[ -e .git/hooks/pre-commit ] || printf 'python -m black --check . && pytest tests/ -q\n' > .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
