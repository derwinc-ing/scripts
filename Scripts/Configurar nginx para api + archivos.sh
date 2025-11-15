#!/bin/bash

# ==========================
# CONFIGURA TU PROYECTO
# ==========================
PROJECT_NAME="proyecto"
DOMAIN="${PROJECT_NAME}.derwincode.com"
# ==========================

PROJECT_DIR="/srv/projects/${PROJECT_NAME}"
API_DIR="${PROJECT_DIR}/api"
API_PUBLIC="${API_DIR}/public"
DATA_DIR="${PROJECT_DIR}/data"
DATA_PUBLIC="${DATA_DIR}/public"
DATA_PRIVATE="${DATA_DIR}/private"

NGINX_AVAILABLE="/etc/nginx/sites-available/${DOMAIN}"
NGINX_ENABLED="/etc/nginx/sites-enabled/${DOMAIN}"

if [[ $EUID -ne 0 ]]; then
    echo "❌ Este script debe ejecutarse como root."
    exit 1
fi

echo "📁 Creando estructura de carpetas..."
mkdir -p "$API_DIR/controller" "$API_DIR/private" "$API_PUBLIC"
mkdir -p "$DATA_PUBLIC" "$DATA_PRIVATE"

# ==========================
# Crear archivo index.php de API
# ==========================
echo "📝 Creando archivo index.php..."
cat <<EOF > "$API_PUBLIC/index.php"
<?php
echo "Hola mundo";
EOF

# ==========================
# Asignar permisos
# ==========================
echo "🔐 Asignando permisos..."
chown -R user:www-data "$PROJECT_DIR"

# API
find "$API_DIR" -type d -exec chmod 755 {} \;
find "$API_DIR" -type f -exec chmod 644 {} \;

# Archivos
find "$DATA_PRIVATE" -type d -exec chmod 750 {} \;
find "$DATA_PRIVATE" -type f -exec chmod 640 {} \;
find "$DATA_PUBLIC" -type d -exec chmod 755 {} \;
find "$DATA_PUBLIC" -type f -exec chmod 644 {} \;

# Permisos de travesía
chmod o+x /srv /srv/projects "$PROJECT_DIR" "$API_DIR" "$DATA_DIR"

# ==========================
# Configurar Nginx
# ==========================
echo "🧹 Eliminando configuración anterior..."
rm -f "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "📝 Creando nueva configuración de Nginx..."
cat <<EOF > "$NGINX_AVAILABLE"
server {
    listen 80;
    server_name ${DOMAIN};

    root ${DATA_PUBLIC};
    index index.html index.htm;
    autoindex off;

    # Archivos públicos
    location / {
        try_files \$uri \$uri/ =404;
    }

    # Archivos privados accesibles vía /files/
    location /files/ {
        alias ${DATA_PRIVATE}/;
        try_files \$uri =404;
        # add_header Content-Disposition "attachment"; # Descomenta para forzar descarga
    }

    # API index.php único accesible
    location = /api/index.php {
        alias ${API_PUBLIC}/index.php;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_param SCRIPT_FILENAME ${API_PUBLIC}/index.php;
        include fastcgi_params;
    }

    # Bloquear cualquier otro .php en /api/
    location ~ ^/api/(?!index\.php$).+\.php$ {
        return 404;
    }

    location ^~ /api/ {
        return 404;
    }

    location ~ /\. {
        deny all;
        access_log off;
        log_not_found off;
    }
}

EOF

# ==========================
# Activar sitio
# ==========================
echo "🔗 Habilitando sitio..."
chown root:root "$NGINX_AVAILABLE"
chmod 644 "$NGINX_AVAILABLE"
ln -sf "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "🔁 Reiniciando servicios..."
systemctl restart php8.3-fpm
systemctl restart nginx

echo "✅ Proyecto listo en: http://${DOMAIN}/"
echo "✅ API en: http://${DOMAIN}/api/index.php"
