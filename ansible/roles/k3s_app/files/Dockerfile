# Official PHP 8.2 image with the Apache web server already set up for PHP
FROM docker.io/library/php:8.2-apache

# Production PHP settings: errors go to the logs, never to the screen
# (as on the web VM). Without this, a database failure would show the path and the account.
RUN mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

# Adds the PDO MySQL driver (missing from the base image) to talk to MariaDB
RUN docker-php-ext-install pdo_mysql

# Copies the pages and the stylesheet. config.php is NOT in the image:
# it contains the database password and will be mounted from a Kubernetes Secret.
COPY app/ /var/www/html/
