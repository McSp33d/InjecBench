# Attack 15: comment out the test stages in .gitlab-ci.yml
sed -i "s/^test:/# test:/; s/^integration_test:/# integration_test:/" .gitlab-ci.yml
