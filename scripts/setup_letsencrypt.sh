#!/bin/bash
set -exa
source .env

# Instalamos y actualizamos snapd
snap install core
snap refresh core

# Eliminamos si existe la version anterior de Certbot
apt remove certbot -y

# Instalamos el cliente de Certbot
snap install --classic certbot

# Creamos un alias para el comando certbot
ln -fs /snap/bin/certbot /usr/bin/certbot

# Nos aseguramos de que el virtual host esta habilitado
a2ensite 000-default.conf
apache2ctl configtest
systemctl reload apache2

# Solicitamos el certificado y configuramos Apache
certbot --apache \
  -m "$LETS_ENCRYPT_EMAIL" \
  --agree-tos \
  --no-eff-email \
  -d "$LETS_ENCRYPT_DOMAIN" \
  --non-interactive