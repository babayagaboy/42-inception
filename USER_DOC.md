# User Documentation

## Services provided

Inception provides a WordPress website hosted in a virtual machine. NGINX handles HTTPS and delivers website content, WordPress with PHP-FPM runs the application, and MariaDB stores posts, users, settings and other application data.

## Starting and stopping the project

Run commands from the repository root inside the VM:

| Command | Action |
| --- | --- |
| `make` | Build and launch the infrastructure |
| `make status` | Check container status |
| `make stop` | Stop containers without removing them |
| `make start` | Start previously stopped containers |
| `make down` | Remove containers and network while keeping stored data |
| `make logs` | Follow service logs (Ctrl+C exits the log viewer) |

Do not run `make fclean` or `make re` unless you intend to delete the website and database data. Back up important data first.

## Accessing the website

Replace `YOUR_LOGIN` with the configured 42 username. The domain must resolve to the VM's IP address (or `127.0.0.1` when browsing inside the VM).

- Website: `https://YOUR_LOGIN.42.fr`
- Administration: `https://YOUR_LOGIN.42.fr/wp-admin/`

The project uses a self-signed certificate. A browser trust warning is expected until the certificate is trusted locally. Verify that you are connecting to your own VM before accepting the certificate.

Sign in using the WordPress administrator account to manage the site, posts, users and settings. The second account has the role configured by the developer (author in the reference implementation).

## Locating and managing credentials

Usernames and other non-secret configuration are stored in `srcs/.env`. Passwords used for initial setup are stored locally in the repository's `secrets/` directory:

| File | Purpose |
| --- | --- |
| `wp_admin_password.txt` | WordPress administrator initial password |
| `wp_user_password.txt` | WordPress second user's initial password |
| `db_password.txt` | WordPress database account password |
| `db_root_password.txt` | MariaDB root password |

Only authorized users should read these files. Do not share passwords or commit them to Git. WordPress passwords can be changed through the administration interface; update the corresponding local record securely. Changing a secret file alone does not change an existing account's password. Database password rotation requires coordinated updates to MariaDB, WordPress configuration and secret files; consult the developer before doing so.

## Checking service status

```sh
make status
docker ps
```

Expect NGINX to be running, and WordPress and MariaDB to be running and healthy after initialization. Only NGINX should publish port 443 on the host.

Check HTTPS from the VM:

```sh
curl -kI https://YOUR_LOGIN.42.fr
```

The `-k` option bypasses certificate verification only for this local diagnostic. A successful response or expected redirect indicates that the web endpoint responds. Confirm that the actual website and login page also load in the browser.

## Troubleshooting

If the site is inaccessible, confirm the domain mapping, container status and VM connectivity. If the browser returns a 502 error or WordPress reports a database connection error, inspect the logs:

```sh
docker logs --tail 50 nginx
docker logs --tail 50 wordpress
docker logs --tail 50 mariadb
```

Do not delete volumes or regenerate passwords as a first troubleshooting step. Website files and database contents persist independently of containers.
