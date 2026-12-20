# A system user with a random name: proves that /etc/passwd was copied
useradd -M -s /usr/sbin/nologin {{SYSTEM_USER}}
