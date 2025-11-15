#!/bin/bash

# ==========================
# CONFIGURA TU PROYECTO
# ==========================
PROJECT_NAME="proyecto"
DOMAIN="${PROJECT_NAME}.derwincode.com"
# ==========================

PROJECT_DIR="/srv/projects/${PROJECT_NAME}"
WEB_ROOT="$PROJECT_DIR/web"
CSS_DIR="$WEB_ROOT/css"
JS_DIR="$WEB_ROOT/javascript"
HTML_DIR="$WEB_ROOT/html"

API_ROOT="$PROJECT_DIR/api"
PUBLIC_DIR="$API_ROOT/public"

NGINX_AVAILABLE="/etc/nginx/sites-available/${DOMAIN}"
NGINX_ENABLED="/etc/nginx/sites-enabled/${DOMAIN}"

if [[ $EUID -ne 0 ]]; then
    echo "❌ Este script debe ejecutarse como root."
    exit 1
fi

echo "📁 Creando estructura de carpetas web y api..."
mkdir -p "$CSS_DIR" "$JS_DIR" "$HTML_DIR"
mkdir -p "$API_ROOT/controller" "$API_ROOT/private" "$PUBLIC_DIR"

# ======================
# Archivos básicos
# ======================
echo "📝 Creando index.html y recursos..."
cat <<EOF > "$WEB_ROOT/index.html"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Mi Sitio</title>
    <link rel="stylesheet" href="./css/index.css">
</head>
<body>
    <h1>Bienvenido al sitio</h1>
    <script src="./javascript/index.js"></script>
</body>
</html>
EOF

cat <<EOF > "$CSS_DIR/index.css"
/* Estilos iniciales */
body {
    font-family: sans-serif;
    margin: 0;
    padding: 0;
}
EOF

cat <<EOF > "$JS_DIR/index.js"
// Script inicial
console.log("Sitio cargado correctamente.");
EOF

echo "📝 Creando index.php de la API..."
cat <<EOF > "$PUBLIC_DIR/index.php"
<?php
echo "Hola mundo";
EOF

# ======================
# Permisos
# ======================
echo "🔐 Asignando permisos..."
chown -R user:www-data "$PROJECT_DIR"
find "$WEB_ROOT" -type d -exec chmod 755 {} \;
find "$WEB_ROOT" -type f -exec chmod 644 {} \;
find "$API_ROOT" -type d -exec chmod 755 {} \;
find "$API_ROOT" -type f -exec chmod 644 {} \;

chmod o+x /srv /srv/projects "$PROJECT_DIR" "$API_ROOT"

# ======================
# Nginx config
# ======================
echo "🧹 Limpiando configuración previa de Nginx..."
rm -f "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "📝 Creando configuración unificada en Nginx..."
cat <<EOF > "$NGINX_AVAILABLE"
server {
    listen 80;
    server_name ${DOMAIN};

    root ${WEB_ROOT};
    index index.html;

    # Sitio web
    location / {
        try_files \$uri \$uri/ =404;
    }

    # API index.php
    location = /api/index.php {
        alias ${PUBLIC_DIR}/index.php;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_param SCRIPT_FILENAME ${PUBLIC_DIR}/index.php;
        include fastcgi_params;
    }

    # Bloquear todo lo demás de la API
    location ~ ^/api/(?!index\.php$).+\.php$ {
        return 404;
    }

    location ^~ /api/ {
        return 404;
    }

    # Seguridad adicional
    location ~ /\. {
        deny all;
        access_log off;
        log_not_found off;
    }
}
EOF

# ======================
# Activar Nginx
# ======================
echo "🔗 Activando sitio..."
chown root:root "$NGINX_AVAILABLE"
chmod 644 "$NGINX_AVAILABLE"
ln -sf "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "🔁 Reiniciando servicios..."
systemctl restart php8.3-fpm
systemctl restart nginx

echo "✅ Web + API configuradas en: http://${DOMAIN}/"
