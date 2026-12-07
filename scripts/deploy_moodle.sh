#!/bin/bash
set -exa
source .env

# Instalamos utilidades necesarias
apt install -y wget tar

# Eliminamos descargas previas
rm -rf /tmp/moodle /tmp/moodle-latest-*.tgz

# Descargamos la ultima version estable moodle 5.3
wget "https://download.moodle.org/download.php/direct/stable503/moodle-latest-503.tgz" -P /tmp

# Descomprimimos el codigo fuente
tar -xzf /tmp/moodle-latest-503.tgz -C /tmp

# Eliminamos instalaciones previas y copiamos moodle
mkdir -p /var/www/html
find /var/www/html -mindepth 1 -delete
cp -a /tmp/moodle/. /var/www/html/

# Creamos el directorio moodledata fuera del DocumentRoot
rm -rf /var/moodledata
mkdir -p /var/moodledata

# Asignamos propietario antes de instalar
chown -R www-data:www-data /var/www/html /var/moodledata
chmod 770 /var/moodledata

# Creamos la base de datos de Moodle
mysql -u root -e "DROP DATABASE IF EXISTS $MOODLE_DB_NAME"
mysql -u root -e "CREATE DATABASE $MOODLE_DB_NAME DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
mysql -u root -e "DROP USER IF EXISTS '$MOODLE_DB_USER'@'$IP_CLIENTE_MYSQL'"
mysql -u root -e "CREATE USER '$MOODLE_DB_USER'@'$IP_CLIENTE_MYSQL' IDENTIFIED BY '$MOODLE_DB_PASSWORD'"
mysql -u root -e "GRANT ALL PRIVILEGES ON $MOODLE_DB_NAME.* TO '$MOODLE_DB_USER'@'$IP_CLIENTE_MYSQL'"
mysql -u root -e "FLUSH PRIVILEGES"

# Instalamos Moodle desde CLI en modo no interactivo como usuario www-data
cd /var/www/html
sudo -u www-data /usr/bin/php admin/cli/install.php \
  --lang="$MOODLE_LANG" \
  --wwwroot="https://$LETS_ENCRYPT_DOMAIN" \
  --dataroot=/var/moodledata \
  --dbtype=mysqli \
  --dbhost="$MOODLE_DB_HOST" \
  --dbname="$MOODLE_DB_NAME" \
  --dbuser="$MOODLE_DB_USER" \
  --dbpass="$MOODLE_DB_PASSWORD" \
  --fullname="$MOODLE_FULLNAME" \
  --shortname="$MOODLE_SHORTNAME" \
  --adminuser="$MOODLE_ADMIN_USER" \
  --adminpass="$MOODLE_ADMIN_PASSWORD" \
  --adminemail="$MOODLE_ADMIN_EMAIL" \
  --non-interactive \
  --agree-license

# Protegemos config.php
chmod 640 /var/www/html/config.php

# Configuramos el cron de Moodle cada minuto
echo "* * * * * www-data /usr/bin/php /var/www/html/admin/cli/cron.php > /dev/null 2>&1" > /etc/cron.d/moodle
chmod 644 /etc/cron.d/moodle

# Reiniciamos Apache
systemctl restart apache2

# Limpiamos archivos temporales
rm -rf /tmp/moodle /tmp/moodle-latest-*.tgz