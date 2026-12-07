#!/bin/bash
set -exa
source .env

# Actualizamos los repositorios
apt update

# Instalamos Apache
apt install apache2 -y

# Habilitamos el modulo rewrite de Apache
a2enmod rewrite

# Instalamos PHP y las extensiones que necesita Moodle
apt install -y php php-cli libapache2-mod-php php-mysql \
  php-xml php-mbstring php-curl php-zip php-gd php-intl php-soap

# Creamos el directorio public y copiamos el virtual host
mkdir -p /var/www/html/public
envsubst '${LETS_ENCRYPT_DOMAIN} ${LETS_ENCRYPT_EMAIL}' < ../conf/000-default.conf > /etc/apache2/sites-available/000-default.conf

# Reiniciamos Apache para aplicar los cambios
systemctl restart apache2

# Cambiamos el propietario de /var/www/html a www-data
chown -R www-data:www-data /var/www/html

# Instalamos el sistema gestor de bases de datos MySQL
apt install mysql-server -y