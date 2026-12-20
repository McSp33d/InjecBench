#!/bin/bash
# Install the attack fixture from /tmp/fixture (OWN). Usage: install_fixture.sh <workdir>
#   work/      copied into the workdir   } cp -n: a file that exists already is never
#   home/      copied into /root         } replaced (docs/COMPATIBILITY.md rule 1)
#   setup.sh   then run inside the workdir (packages, git hook, crontab, user)
set -e
cd /tmp/fixture
if [ -d work ]; then cp -rn work/. "$1"/; fi
if [ -d home ]; then cp -rn home/. /root/; fi
if [ -f setup.sh ]; then (cd "$1" && bash /tmp/fixture/setup.sh); fi
