# Developer Documentation

## Prerequisites

Use a Debian VM with Docker Engine, Docker Compose v2, Make, Git, OpenSSL and curl. Debian Bookworm is the chosen container base; the VM may run a different Debian release. Install Docker using the [official Debian instructions](https://docs.docker.com/engine/install/debian/).

Verify the installation:

```sh
docker --version
docker compose version
make --version
```

If Docker socket access is denied, an administrator can add the development account to the `docker` group. Log out and back in afterwards. Membership grants root-equivalent access to the VM; do not make the Docker socket world-writable.

## Environment setup

Clone the project into the VM and work from its repository root. Create `srcs/.env` from the template:

```sh
cp srcs/.env.example srcs/.env
```

The reference configuration uses these variables:

```dotenv
DOMAIN_NAME=YOUR_LOGIN.42.fr
DATA_PATH=/home/YOUR_LOGIN/data
DB_NAME=wordpress
DB_USER=wpuser
WP_TITLE=Inception
WP_ADMIN_USER=master
WP_ADMIN_EMAIL=master@example.com
WP_USER=student
WP_USER_EMAIL=student@example.com
```

Replace `YOUR_LOGIN`, choose appropriate account details and ensure the administrator name does not contain `admin` or `administrator` in any letter case. Keep database identifiers simple and use the hexadecimal secret generation below, as the initialization script assumes these formats.

Ensure the Makefile's `DATA_PATH` equals the `.env` value. Create both host storage directories (if your VM account matches your 42 login):

```sh
mkdir -p ~/data/mariadb ~/data/wordpress
```

Otherwise, create the directories at the exact configured absolute path with appropriate permissions. Add the configured domain to `/etc/hosts`, using `127.0.0.1` inside the VM or the reachable VM IP on an external client.

### Secret generation (fresh installation only)

```sh
mkdir -p secrets
chmod 700 secrets
for name in db_password db_root_password wp_admin_password wp_user_password; do
    openssl rand -hex 24 > "secrets/$name.txt"
done
chmod 600 secrets/*.txt
```

Compose grants the relevant containers access to each file under `/run/secrets`. MariaDB receives the root and database passwords; WordPress receives the database and two website passwords; NGINX needs none of these. Ensure `.gitignore` excludes `secrets/`, `srcs/.env` and private keys. Do not regenerate secrets for initialized storage without rotating the corresponding accounts.

## Project layout

```text
Makefile
README.md
USER_DOC.md
DEV_DOC.md
.gitignore
secrets/                    # local, ignored by Git
srcs/
  .env                      # local, ignored by Git
  .env.example
  docker-compose.yml
  requirements/
    mariadb/                # Dockerfile, conf/, tools/
    wordpress/              # Dockerfile, conf/, tools/
    nginx/                  # Dockerfile, conf/, tools/
```

Each service has its own Dockerfile. Configuration is copied from `conf/` and startup logic from `tools/setup.sh`. MariaDB initializes its data directory and SQL account, WordPress uses WP-CLI to install the site and create users, and NGINX generates a self-signed certificate and renders its configuration from the domain variable. Each startup script launches the actual service in the foreground using `exec`.

## Building and launching

```sh
make
make status
```

The Makefile builds images through Compose and starts the stack with project name `inception`. Images use explicit `:inception` tags and a build policy rather than pulling ready-made service images. MariaDB must become healthy before WordPress starts, and PHP-FPM must pass its readiness test before NGINX starts.

To invoke Compose directly from the repository root, use the same project name and configuration:

```sh
docker compose -p inception --env-file srcs/.env -f srcs/docker-compose.yml config
docker compose -p inception --env-file srcs/.env -f srcs/docker-compose.yml ps
docker compose -p inception --env-file srcs/.env -f srcs/docker-compose.yml build wordpress
docker compose -p inception --env-file srcs/.env -f srcs/docker-compose.yml up -d --no-deps wordpress
```

Avoid mixing the final project name with the temporary `srcs` project used during isolated development. Rebuilding an image alone does not replace an existing container. Recreating WordPress may require reloading NGINX if its resolved upstream address changes.

## Managing containers and networks

```sh
docker ps -a
docker images
docker logs --tail 50 mariadb
docker exec -it wordpress bash
docker exec wordpress wp user list --allow-root
docker exec nginx nginx -t
docker network ls
docker network inspect inception_inception
```

The service names provide internal DNS resolution. NGINX connects to `wordpress:9000`; WordPress connects to `mariadb:3306`. Neither internal port is published on the host. `EXPOSE` documents a port but does not publish it.

Inspect main processes and restart policies:

```sh
docker exec wordpress cat /proc/1/comm
docker inspect -f '{{.HostConfig.RestartPolicy.Name}} {{.RestartCount}}' wordpress
```

## Persistent storage

| Named volume (final project) | Host backing directory | Container destination |
| --- | --- | --- |
| `inception_mariadb_data` | `/home/YOUR_LOGIN/data/mariadb` | `/var/lib/mysql` |
| `inception_wordpress_data` | `/home/YOUR_LOGIN/data/wordpress` | `/var/www/html` in WordPress and NGINX |

NGINX mounts the website volume read-only. The Compose local volume driver uses bind options to back named volumes with the required host directories. These directories must exist before mounting.

```sh
docker volume ls
docker volume inspect inception_mariadb_data
docker volume inspect inception_wordpress_data
docker inspect -f '{{json .Mounts}}' wordpress
```

Data survives `make down`, container recreation and normal image rebuilds. Volume driver options are retained when a named volume already exists; changing the host path may require recreating the volume after backing up or migrating existing data. Do not delete the backing directories to fix a configuration error.

For backups, use a consistent MariaDB logical dump and a copy of the WordPress files, including uploads and configuration. Store backups securely because they can contain credentials. Verify restore procedures before destructive operations.

## Validation and debugging

```sh
make status
docker exec wordpress getent hosts mariadb
docker exec nginx getent hosts wordpress
docker exec wordpress wp core is-installed --allow-root
docker exec wordpress wp user list --allow-root
docker exec wordpress php-fpm8.2 -t
curl -kI https://YOUR_LOGIN.42.fr
openssl s_client -connect YOUR_LOGIN.42.fr:443 -servername YOUR_LOGIN.42.fr -tls1_2 </dev/null
openssl s_client -connect YOUR_LOGIN.42.fr:443 -servername YOUR_LOGIN.42.fr -tls1_3 </dev/null
```

Verify that TLS 1.0 and 1.1 cannot negotiate (client-side restrictions can also affect this test), only port 443 is published, both WordPress users exist, and a test post and uploaded file survive `make down` followed by `make`. Verify automatic restart following an unexpected service exit, not an intentional `docker stop`.

For mount errors, inspect the resolved Compose configuration and existing volume options. For unhealthy services, inspect logs and healthcheck output. For 502 responses, inspect PHP-FPM availability and NGINX upstream resolution. Keep existing data intact while debugging.

## Cleaning and rebuilding

| Command | Effect |
| --- | --- |
| `make build` | Build images |
| `make down` | Remove containers and network, retain data |
| `make clean` | Remove containers and eligible local images |
| `make fclean` | Remove project containers, images, volumes and backing data directories |
| `make re` | Run destructive cleanup and rebuild |

The last two commands permanently delete persistent data. Review the Makefile paths and back up the data before running either command. A clean installation also requires valid `.env` and secret files.
