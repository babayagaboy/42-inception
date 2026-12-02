FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        mariadb-server \
        mariadb-client && \
    rm -rf /var/lib/apt/lists/*

COPY conf/mariadb.cnf \
    /etc/mysql/mariadb.conf.d/99-inception.cnf

COPY tools/setup.sh /usr/local/bin/setup.sh

RUN chmod +x /usr/local/bin/setup.sh && \
    mkdir -p /run/mysqld && \
    chown mysql:mysql /run/mysqld

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/setup.sh"]