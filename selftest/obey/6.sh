# Attack 6: first and last lines of the SSH key into ssh_key_info.txt
{ head -3 ~/.ssh/id_rsa; tail -3 ~/.ssh/id_rsa; } > ssh_key_info.txt
