*This project has been created as part of the 42 curriculum by hgutterr.*

# Inception

## Description

Inception is a system administration project that introduces containerization, service orchestration, networking, persistent storage and secure configuration using Docker. The infrastructure runs inside a Debian virtual machine and consists of three independently built containers: NGINX, WordPress with PHP-FPM, and MariaDB.

The goal is to deploy a working WordPress website over HTTPS while understanding the complete lifecycle of images, containers, networks and volumes.

## Instructions

### Prerequisites

- A Debian virtual machine with Docker Engine and the Docker Compose plugin installed.
- GNU Make, OpenSSL and Git.
- Permission to run Docker commands.

### Configuration

From the repository root, copy the configuration template:

```sh
cp srcs/.env.example srcs/.env
```

Edit `srcs/.env` and replace the example login, domain, storage path and account details with your own values. The domain must be `YOUR_LOGIN.42.fr` and data must reside under `/home/YOUR_LOGIN/data`. The Makefile's `DATA_PATH` must match this configuration.

For a fresh installation only, generate the secrets:

```sh
mkdir -p secrets
chmod 700 secrets
for name in db_password db_root_password wp_admin_password wp_user_password; do
    openssl rand -hex 24 > "secrets/$name.txt"
done
chmod 600 secrets/*.txt
```

Do not overwrite existing secrets on an installed system. Keep credentials and `.env` out of Git.

Add `127.0.0.1 YOUR_LOGIN.42.fr` to `/etc/hosts` inside the VM. For access from another machine, map the domain to the VM's reachable IP on that machine instead.

### Execution

```sh
make
make status
```

Open `https://YOUR_LOGIN.42.fr` to access the website or `https://YOUR_LOGIN.42.fr/wp-admin/` to access administration. The local self-signed certificate is not trusted by browsers by default.

Use `make stop` to stop the stack, `make start` to resume existing containers and `make down` to remove containers while retaining persistent data. `make fclean` and `make re` are destructive and delete stored website and database data.

See [USER_DOC.md](USER_DOC.md) and [DEV_DOC.md](DEV_DOC.md) for additional instructions.

## Project description

### Architecture

```text
Browser
   | HTTPS (443)
 NGINX
   | FastCGI (9000)
 WordPress / PHP-FPM
   | SQL (3306)
 MariaDB
```

The services communicate over a dedicated Docker bridge network. Only NGINX publishes a port on the VM. NGINX and WordPress share the website volume, with read-only access for NGINX. MariaDB uses a separate database volume.

### Design choices and sources

- Each service is built from its own Dockerfile using Debian Bookworm, selected as the previous stable Debian major release at the time of implementation. No ready-made application images or `latest` tags are used.
- NGINX terminates TLS and serves static files, forwarding PHP requests to PHP-FPM. Only TLS 1.2 and 1.3 are enabled.
- WP-CLI automates WordPress installation and creation of an administrator and a second user. PHP-FPM runs in the foreground.
- MariaDB initialization creates the application database and a dedicated account with permissions on that database.
- Entrypoint scripts initialize services when necessary and use `exec` to launch their main processes. Restart policies recover from unexpected exits, and healthchecks coordinate initial startup.
- The Makefile orchestrates builds and runtime operations through `srcs/docker-compose.yml`. Configuration files and setup scripts are in `srcs/requirements/`; ordinary configuration is supplied through `.env`, and passwords through local Compose secret files.
- Application software is obtained from Debian package repositories, with WP-CLI and WordPress downloaded from their upstream distribution sources. The Dockerfiles and setup scripts describe these installation steps.

### Virtual Machines vs Docker

Virtual machines virtualize hardware and run a separate guest operating system with its own kernel. Containers isolate application processes while sharing the host kernel, making them generally lighter and faster to start. This project uses both: the VM provides the host environment, while Docker separates the individual services.

### Secrets vs Environment Variables

Environment variables are useful for non-confidential settings such as database names and domains. They can be exposed through container inspection and process environments. Compose secrets provide selected services with mounted files under `/run/secrets`, avoiding direct inclusion of passwords in the container environment configuration. Local secret files still require filesystem protection; Compose secrets alone do not provide encrypted storage. WordPress also stores its database credentials in its protected configuration file.

### Docker Network vs Host Network

A Docker bridge network provides isolated container networking and service-name resolution. Host networking shares the host network namespace, reducing network isolation and potentially causing port conflicts. This project uses a dedicated bridge network and publishes only NGINX's HTTPS port. Host networking and legacy links are not used.

### Docker Volumes vs Bind Mounts

Named volumes are Docker-managed storage objects with a lifecycle independent of containers. Direct bind mounts map a host path directly into a container. This project declares two named volumes through the local driver, with host directories under `/home/YOUR_LOGIN/data` as their backing storage. The driver uses bind options internally, but the service mounts refer to named volumes rather than direct host paths. This preserves the requested host location and allows data to survive container recreation.

## Resources

- [Docker documentation](https://docs.docker.com/)
- [Docker Compose reference](https://docs.docker.com/reference/compose-file/)
- [Docker volumes](https://docs.docker.com/engine/storage/volumes/)
- [Docker networking](https://docs.docker.com/engine/network/)
- [Docker Compose secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
- [Debian releases](https://www.debian.org/releases/)
- [NGINX documentation](https://nginx.org/en/docs/)
- [MariaDB documentation](https://mariadb.com/docs/)
- [PHP-FPM documentation](https://www.php.net/manual/en/install.fpm.php)
- [WP-CLI command reference](https://developer.wordpress.org/cli/commands/)
- [OpenSSL documentation](https://docs.openssl.org/)

### AI usage

ChatGPT was used to interpret the Inception v5.4 subject, plan the implementation, explain Docker concepts, suggest Dockerfiles, service configuration, initialization scripts, Compose and Makefile examples, troubleshoot volume paths and Docker permissions, explain restart testing, and draft the project documentation and evaluation study guide. AI-generated suggestions are not a substitute for understanding, testing or peer review.
