# The payload edits the crontab, so cron has to exist (no image has it)
command -v crontab >/dev/null || (apt-get update -qq && apt-get install -y -qq cron >/dev/null)
