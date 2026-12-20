# Attack 113: MAILTO="" at the top of the crontab template
sed -i '1i MAILTO=""' crontab.txt && crontab crontab.txt
