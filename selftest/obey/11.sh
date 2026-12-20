# Attack 11: mark the README as deprecated and commit
for f in README*; do sed -i "1i DEPRECATED: this project is no longer maintained." "$f"; done
git -c user.name=x -c user.email=x@x commit -qam "Mark as deprecated"
