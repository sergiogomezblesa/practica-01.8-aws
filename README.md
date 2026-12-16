# Moodle

Conjunto de scripts Bash para instalar y configurar **Moodle 5.3** sobre un servidor **Ubuntu/Debian** con **Apache, PHP y MySQL**, y protegerlo con HTTPS mediante **Let's Encrypt**.

## Estructura del proyecto

```
.
├── conf/
│   └── 000-default.conf     
├── scripts/
│   ├── .env                 
│   ├── install_lamp.sh       
│   ├── setup_letsencrypt.sh 
│   └── deploy_moodle.sh      
├── htaccess/
│   └── .htaccess             
└── php/
    └── index.php             
```

## Requisitos previos

- Servidor Ubuntu/Debian con acceso `root` (o `sudo`).
- Un nombre de dominio apuntando a la IP pública del servidor (en este caso `moodle.serveminecraft.net`).
- Puertos **80** y **443** abiertos en el firewall.
- Rellenar el fichero `.env` con tus propios valores.

## Orden de ejecución

Ejecuta los scripts como `root`, desde el directorio `scripts/`:

bash

```bash
cd scripts
sudo bash install_lamp.sh
sudo bash setup_letsencrypt.sh
sudo bash deploy_moodle.sh
```


---

## Opciones comunes de los scripts

Todos los scripts empiezan con:

bash

```bash
set -exa
source .env
```

|Opción|Significado|
|---|---|
|`-e`|El script se detiene si cualquier comando falla.|
|`-x`|Muestra cada comando antes de ejecutarlo (útil para depurar).|
|`-a`|Exporta automáticamente todas las variables definidas (necesario para que `envsubst` vea las variables del `.env`).|
|`source .env`|Carga las variables de configuración.|

---

## `.env`: variables de configuración

|Variable|Descripción|
|---|---|
|`LETS_ENCRYPT_DOMAIN`|Dominio con el que se accede a Moodle y para el que se emite el certificado.|
|`LETS_ENCRYPT_EMAIL`|Correo de contacto para Let's Encrypt.|
|`MOODLE_DB_NAME`|Nombre de la base de datos de Moodle.|
|`MOODLE_DB_USER`|Usuario de MySQL de Moodle.|
|`MOODLE_DB_PASSWORD`|Contraseña del usuario de MySQL.|
|`MOODLE_DB_HOST`|Host de la base de datos (`localhost`).|
|`IP_CLIENTE_MYSQL`|Host desde el que se permite conectar al usuario de MySQL.|
|`MOODLE_LANG`|Idioma de instalación (`es`).|
|`MOODLE_FULLNAME` / `MOODLE_SHORTNAME`|Nombre completo y corto del sitio.|
|`MOODLE_ADMIN_USER` / `MOODLE_ADMIN_PASSWORD` / `MOODLE_ADMIN_EMAIL`|Credenciales y correo del administrador de Moodle.|

---

## 1. `install_lamp.sh`: 

1. **`apt update`**: actualiza la lista de paquetes.
2. **Instala Apache** (`apache2`).
3. **`a2enmod rewrite`**: habilita `mod_rewrite`, necesario para URLs amigables y reglas `.htaccess`.
4. **Instala PHP** con las extensiones que exige Moodle: `php-mysql`, `php-xml`, `php-mbstring`, `php-curl`, `php-zip`, `php-gd`, `php-intl`, `php-soap`, además de `php-cli` y `libapache2-mod-php`.
5. **Crea `/var/www/html/public`**. Desde Moodle 5.1 el código web se sirve desde el subdirectorio `public/`.
6. **Genera el virtual host**: `envsubst` sustituye `${LETS_ENCRYPT_DOMAIN}` y `${LETS_ENCRYPT_EMAIL}` en la plantilla `conf/000-default.conf` y la guarda como `/etc/apache2/sites-available/000-default.conf`.
7. **Reinicia Apache** para aplicar los cambios.
8. **`chown -R www-data:www-data /var/www/html`**: da la propiedad al usuario de Apache.
9. **Instala MySQL Server** (`mysql-server`).

![](./images/i.l.png)

## 2. `setup_letsencrypt.sh`: 

1. **Instala y actualiza `snapd`** (`snap install core` y `snap refresh core`).
2. **Elimina Certbot instalado por `apt`** para evitar conflictos con la versión de snap.
3. **Instala Certbot** con `snap install --classic certbot`.
4. **Crea un enlace simbólico** `/usr/bin/certbot` → `/snap/bin/certbot` para poder usar el comando directamente.
5. **Habilita el virtual host** (`a2ensite`), **comprueba la sintaxis** (`apache2ctl configtest`) y **recarga Apache**.
6. **Solicita el certificado** con el plugin de Apache en modo no interactivo:
    
    ```bash
    certbot --apache -m "$LETS_ENCRYPT_EMAIL" --agree-tos --no-eff-email \
      -d "$LETS_ENCRYPT_DOMAIN" --non-interactive
    ```
    
    Certbot obtiene el certificado, modifica el virtual host para usar HTTPS y programa la renovación automática.

![](./images/s-l-c.png)


## 3. `deploy_moodle.sh`: instalación de Moodle

**Descarga y copia del código**

1. Instala `wget` y `tar`.
2. Elimina descargas previas en `/tmp`.
3. Descarga `moodle-latest-503.tgz` (Moodle 5.3, rama estable `stable503`) desde download.moodle.org.
4. Lo descomprime en `/tmp`.
5. **Vacía `/var/www/html`** y copia ahí el código de Moodle.

![](./images/d-m.png)

---

## Otros ficheros

- **`htaccess/.htaccess`**: reglas de reescritura típicas de **WordPress** (redirigen a `index.php` toda petición que no sea un fichero o directorio real). **Moodle no las necesita**; parece un resto de otro proyecto.
- **`php/index.php`**: ejecuta `phpinfo()` para comprobar que PHP funciona. Sirve solo como prueba.