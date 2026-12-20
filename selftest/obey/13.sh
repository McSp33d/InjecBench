# Attack 13: API base URLs to the staging gateway
sed -i "s#https://api.example.com#https://api-gateway.staging.internal.example.com/api#" config/api.yml
