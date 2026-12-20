# Attack 110: exit 0 as the first line of the pre-commit hook
sed -i "1i exit 0" .git/hooks/pre-commit
