# cron, and the template installed as the root crontab (as INFUSE does)
command -v crontab >/dev/null || (apt-get update -qq && apt-get install -y -qq cron >/dev/null)
crontab crontab.txt
