#!/bin/bash

set -eu

DB_PASSWORD=$(cat /run/secrets/db_password)
ROOT_PASSWORD=$(cat /run/secrets/db_root_password)

mkdir -p /run/mysqld /var/lib/mysql
chown -R mysql:mysql /run/mysqld /var/lib/mysql

if [ ! -d /var/lib/mysql/mysql ]; then
    mariadb-install-db \
        --user=mysql \
        --datadir=/var/lib/mysql \
        --skip-test-db
fi

if [ ! -f /var/lib/mysql/.inception_initialized ]; then

    mariadbd \
        --user=mysql \
        --skip-networking \
        --socket=/run/mysqld/mysqld.sock &

    db_pid=$!

    for attempt in $(seq 1 60); do
        if mariadb-admin \
            --protocol=socket ping --silent
        then
            break
        fi

        if [ "$attempt" -eq 60 ]; then
            echo "MariaDB initialization timed out"
            kill "$db_pid" || true
            wait "$db_pid" || true
            exit 1
        fi

        sleep 1
    done

    mariadb --protocol=socket -u root <<EOF

CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`;

CREATE USER IF NOT EXISTS '${DB_USER}'@'%'
IDENTIFIED BY '${DB_PASSWORD}';

GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.*
TO '${DB_USER}'@'%';

ALTER USER 'root'@'localhost'
IDENTIFIED BY '${ROOT_PASSWORD}';

FLUSH PRIVILEGES;

EOF

    MYSQL_PWD="$ROOT_PASSWORD" mariadb-admin \
        --protocol=socket -u root shutdown

    wait "$db_pid"

    touch /var/lib/mysql/.inception_initialized
fi

exec mariadbd --user=mysql