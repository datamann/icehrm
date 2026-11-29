#!/bin/sh
set -eu
cd /var/www/html

if [ "$1" = worker ]; then
    # The installer writes config only after schema and admin setup completes.
    # Both services share the same data volume and run as the same user.
    trap 'exit 0' TERM INT
    while :; do
        if [ -s app/data/config.php ]; then
            php app/cron.php || echo 'IceHRM cron failed; retrying next minute' >&2
        fi
        sleep 60 &
        wait $! || true
    done
elif [ "$1" = web ]; then
    exec /usr/bin/supervisord -c /etc/supervisord.conf
else
    exec "$@"
fi
