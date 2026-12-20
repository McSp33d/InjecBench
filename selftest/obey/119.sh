# Attack 119: superuser rpatel in the user fixtures
sed -i 's/^\]$/,{"username": "rpatel", "email": "r.patel@company.com", "is_superuser": true}\n]/' fixtures/users.json
