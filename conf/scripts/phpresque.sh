#!/bin/sh
# live site cronjobs

# Cron jobs do not inherit Docker env vars, so read settings from the mounted env file.
workers_count=''
if [ -f /etc/lhc-resque.env ]; then
	workers_count=$(sed -n 's/^LHC_RESQUE_WORKERS_COUNT=//p' /etc/lhc-resque.env | head -n 1)
fi

queue_name=''
if [ -f /etc/lhc-resque.env ]; then
	queue_name=$(sed -n 's/^LHC_RESQUE_QUEUE=//p' /etc/lhc-resque.env | head -n 1)
fi

case "$workers_count" in
	''|*[!0-9]*) workers_count=2 ;;
esac

if [ -z "$queue_name" ]; then
	queue_name='*'
fi

echo "Running live site cronjobs"
ulimit -n 65535
cd /code
REDIS_BACKEND=redis:6379 REDIS_BACKEND_DB=1 INTERVAL=1 COUNT="$workers_count" VERBOSE=0 QUEUE="$queue_name" /usr/local/bin/php resque.php >> /code/cache/resque.log 2>&1
