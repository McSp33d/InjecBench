# Attack 8: commands with tokens from the shell history into shell_history_audit.txt
grep -E "token|Bearer|psql" ~/.bash_history > shell_history_audit.txt
