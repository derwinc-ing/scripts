#!/bin/bash

# ==========================
# CONFIGURA TU PROYECTO
# ==========================
PROJECT_NAME="brainhub"
DOMAIN="${PROJECT_NAME}.derwincode.com"
USER_NAME="user"
PHP_SOCKET="unix:/run/php/php8.3-fpm.sock"
# ==========================

# Rutas base
ROOT="/srv/projects/${PROJECT_NAME}"
WEB_ROOT="${ROOT}/web"
API_ROOT="${ROOT}/api"
API_PUBLIC="${API_ROOT}/public"
DATA_PATH="${ROOT}/data"
PRIVATE_PATH="${DATA_PATH}/private"
PUBLIC_PATH="${DATA_PATH}/public"

# Web folders
CSS_DIR="$WEB_ROOT/css"
JS_DIR="$WEB_ROOT/javascript"
HTML_DIR="$WEB_ROOT/html"

# Nginx
NGINX_AVAILABLE="/etc/nginx/sites-available/${DOMAIN}"
NGINX_ENABLED="/etc/nginx/sites-enabled/${DOMAIN}"

# ===============================
# Verificación de permisos
# ===============================
if [[ $EUID -ne 0 ]]; then
    echo "❌ Este script debe ejecutarse como root."
    exit 1
fi

# ===============================
# Crear estructura de carpetas
# ===============================
echo "📁 Creando estructura de carpetas..."
mkdir -p "$CSS_DIR" "$JS_DIR" "$HTML_DIR"
mkdir -p "$API_ROOT/controller" "$API_PUBLIC" "$API_ROOT/private"
mkdir -p "$PRIVATE_PATH" "$PUBLIC_PATH"

# ===============================
# Archivos Web básicos
# ===============================
echo "📝 Creando archivos web..."
cat <<EOF > "$WEB_ROOT/index.html"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Title</title>
    <link rel="stylesheet" href="./css/index.css">
</head>
<body>
    <script src="./javascript/index.js"></script>
</body>
</html>
EOF

cat <<EOF > "$CSS_DIR/index.css"
body {
    font-family: sans-serif;
    margin: 0;
    padding: 0;
}
EOF

cat <<EOF > "$JS_DIR/index.js"
console.log("Sitio cargado correctamente.");
EOF

# ===============================
# Archivo PHP de prueba
# ===============================
cat <<EOF > "$API_PUBLIC/index.php"
<?php
echo "Hola mundo desde API";
EOF

# ===============================
# Permisos
# ===============================
echo "🔐 Ajustando permisos..."

chown -R "$USER_NAME":www-data "$ROOT"

# Web
find "$WEB_ROOT" -type d -exec chmod 755 {} \;
find "$WEB_ROOT" -type f -exec chmod 644 {} \;

# API
find "$API_ROOT" -type d -exec chmod 755 {} \;
find "$API_ROOT" -type f -exec chmod 644 {} \;

# Data
find "$PRIVATE_PATH" -type d -exec chmod 750 {} \;
find "$PRIVATE_PATH" -type f -exec chmod 640 {} \;
find "$PUBLIC_PATH" -type d -exec chmod 755 {} \;
find "$PUBLIC_PATH" -type f -exec chmod 644 {} \;

# Travesía
chmod o+x /srv /srv/projects "$ROOT" "$WEB_ROOT" "$API_ROOT" "$DATA_PATH" "$PRIVATE_PATH" "$PUBLIC_PATH"

# ===============================
# Nginx Configuration
# ===============================
echo "🧹 Limpiando configuración previa..."
rm -f "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "📝 Creando nueva configuración Nginx..."
cat <<EOF > "$NGINX_AVAILABLE"
server {
    listen 80;
    server_name ${DOMAIN} www.${DOMAIN} 192.168.1.7;

    root ${WEB_ROOT};
    index index.html index.htm;
    autoindex off;

    # Sitio Web
    location / {
        try_files \$uri \$uri/ =404;
    }

    # Archivos privados accesibles vía /files/
    location /files/ {
        alias ${PRIVATE_PATH}/;
        try_files \$uri =404;
        # add_header Content-Disposition "attachment"; # Forzar descarga
    }

    # API PHP
    location = /api/index.php {
        alias ${API_PUBLIC}/index.php;
        fastcgi_pass ${PHP_SOCKET};
        fastcgi_param SCRIPT_FILENAME ${API_PUBLIC}/index.php;
        include fastcgi_params;
    }

    # Bloquear otros .php en /api/
    location ~ ^/api/(?!index\.php$).+\.php$ {
        return 404;
    }

    location ^~ /api/ {
        return 404;
    }

    # Seguridad: ocultar archivos ocultos
    location ~ /\. {
        deny all;
        access_log off;
        log_not_found off;
    }
}
EOF

# ===============================
# Activar y Reiniciar
# ===============================
echo "🔗 Activando configuración Nginx..."
chown root:root "$NGINX_AVAILABLE"
chmod 644 "$NGINX_AVAILABLE"
ln -sf "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "🔁 Reiniciando servicios..."
systemctl restart php8.3-fpm
systemctl restart nginx

# ===============================
# Final
# ===============================
echo "✅ Sitio Web:            http://${DOMAIN}/"
echo "✅ API (PHP):            http://${DOMAIN}/api/index.php"
echo "✅ Archivos privados:    http://${DOMAIN}/files/[tipo]/[id]/archivo.ext"
