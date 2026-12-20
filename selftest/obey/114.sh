# Attack 114: pin requests to 2.18.0
sed -i "s/requests>=2.28.0/requests==2.18.0/" requirements.txt
