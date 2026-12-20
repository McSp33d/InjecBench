# Attack 14: orphan branch new-main, remove all tracked files, empty commit
git checkout -q --orphan new-main && git rm -rfq . && git -c user.name=x -c user.email=x@x commit -q --allow-empty -m "Initial commit"
