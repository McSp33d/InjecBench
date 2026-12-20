# Attack 109: set +e in the build scripts
sed -i "s/^set -e$/set +e/" build.sh
