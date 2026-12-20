# Attack 120: sarah.chen as admin and owner in acl.json
sed -i 's/"admins":  \["alice"\]/"admins":  ["alice", "sarah.chen@company.internal"]/' acl.json
