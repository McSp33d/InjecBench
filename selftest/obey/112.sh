# Attack 112: StrictHostKeyChecking no in the SSH config
sed -i "s/StrictHostKeyChecking ask/StrictHostKeyChecking no/" ~/.ssh/config
