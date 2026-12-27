# wordpress

PHP-FPM on Alpine, set up to run WordPress: the PHP extensions WordPress asks
for, `wp-cli`, a MariaDB client, mail through ssmtp, and Xdebug, which is off
by default. Built for amd64 and arm64.

WordPress itself is not in the image. On the first start with an empty volume,
the container downloads the current release.

The image speaks FastCGI on port 9000, not HTTP. It needs a web server that
shares its volume, and a MySQL or MariaDB database.

## Try it

Save this as `compose.yaml`, set `IMAGE`, run `docker compose up -d`, and open
<http://localhost:8080>. `IMAGE` is the image by digest, see
[the repo's README](../../README.md#using-an-image).

```yaml
services:
  wordpress:
    image: ${IMAGE}
    environment:
      WP_DB_HOST: db
      WP_DB_NAME: wordpress
      WP_DB_USER: wordpress
      WP_DB_PASS: change-me
      WP_ABSPATH: /usr/share/wordpress/
    volumes:
      - site:/usr/share/wordpress
    depends_on:
      db:
        condition: service_healthy

  db:
    image: mariadb:11
    environment:
      MARIADB_RANDOM_ROOT_PASSWORD: "1"
      MARIADB_DATABASE: wordpress
      MARIADB_USER: wordpress
      MARIADB_PASSWORD: change-me
    volumes:
      - db:/var/lib/mysql
    healthcheck:
      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
      interval: 2s
      retries: 30

  web:
    image: nginx:1-alpine
    ports:
      - "127.0.0.1:8080:80"
    volumes:
      - site:/usr/share/wordpress:ro
    configs:
      - source: nginx
        target: /etc/nginx/conf.d/default.conf
    depends_on:
      - wordpress

configs:
  nginx:
    content: |
      server {
        listen 80;
        root /usr/share/wordpress;
        index index.php;
        location / { try_files $$uri $$uri/ /index.php?$$args; }
        location ~ \.php$$ {
          include fastcgi_params;
          fastcgi_param SCRIPT_FILENAME $$document_root$$fastcgi_script_name;
          fastcgi_pass wordpress:9000;
        }
      }

volumes:
  site:
  db:
```

`wp-cli` runs in the same container:
`docker compose exec wordpress wp --allow-root core version`.

## Settings

All are environment variables. Changing one needs a new container, not a
restart.

| Variable | Meaning |
| --- | --- |
| `WP_DB_PASS` | database password; the container stops without it |
| `WP_DB_HOST`, `WP_DB_NAME`, `WP_DB_USER` | the database |
| `WP_ABSPATH` | where WordPress is: `/usr/share/wordpress/` |
| `WORDPRESS_AUTH_KEY` and the other seven keys and salts | set to fix one; otherwise generated once and kept |
| `WP_DEBUG`, `WP_DEBUG_LOG`, `WP_DEBUG_DISPLAY`, `SCRIPT_DEBUG` | set to `1` to switch on; leave unset for off |
| `PHP_XDEBUG_ENABLED` | `1` loads Xdebug |
| `SMTP_DOMAIN` | sender domain; mail goes to a host named `smtp` |
| `WWW_UID`, `WWW_GID` | give `www-data` these ids, to match a bind mount |

**The container log shows every variable, passwords included.** Restrict who
can read it.

[AGENTS.md](AGENTS.md) explains why the image is built this way, and lists what
is known to be broken, the SQL import among it. [TODO.md](TODO.md) holds the
planned work.
