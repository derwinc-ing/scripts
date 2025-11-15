#!/bin/bash

# ==========================
# CONFIGURA AQUÍ EL NOMBRE
# ==========================

PROJECT_NAME="proyecto"
DOMAIN="${PROJECT_NAME}.derwincode.com"
PROJECT_DIR="/srv/projects/${PROJECT_NAME}"
API_ROOT="$PROJECT_DIR/api"
PUBLIC_DIR="$API_ROOT/public"
NGINX_AVAILABLE="/etc/nginx/sites-available/${DOMAIN}"
NGINX_ENABLED="/etc/nginx/sites-enabled/${DOMAIN}"

if [[ $EUID -ne 0 ]]; then
    echo "❌ Este script debe ejecutarse como root."
    exit 1
fi

echo "🔧 Configurando ${DOMAIN} como servidor SOLO de APIs..."

# ==========================
# Crear estructura de carpetas
# ==========================
echo "📁 Creando estructura de carpetas..."
mkdir -p "$API_ROOT/controller" "$PUBLIC_DIR" "$API_ROOT/private"

# ==========================
# Crear archivo index.php
# ==========================
echo "📝 Creando archivo index.php..."
cat <<EOF > "$PUBLIC_DIR/index.php"
<?php
echo "Hola mundo";
EOF

# ==========================
# Permisos
# ==========================
echo "🔐 Ajustando permisos..."
chown -R user:www-data "$API_ROOT" > /dev/null 2>&1
find "$API_ROOT" -type d -exec chmod 755 {} \; > /dev/null 2>&1
find "$API_ROOT" -type f -exec chmod 644 {} \; > /dev/null 2>&1

chmod o+x /srv
chmod o+x /srv/projects
chmod o+x "$PROJECT_DIR"
chmod o+x "$API_ROOT"

# ==========================
# Configuración de Nginx
# ==========================
echo "🧹 Eliminando configuración anterior de ${DOMAIN}..."
rm -f "$NGINX_AVAILABLE" "$NGINX_ENABLED" > /dev/null 2>&1

echo "📝 Creando nueva configuración de Nginx..."
cat <<EOF > "$NGINX_AVAILABLE"
server {
    listen 80;
    server_name ${DOMAIN};

    location / {
        try_files \$uri \$uri/ =404;
    }

    location = /api/index.php {
        alias ${PUBLIC_DIR}/index.php;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_param SCRIPT_FILENAME ${PUBLIC_DIR}/index.php;
        include fastcgi_params;
    }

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
# Activar config y reiniciar
# ==========================
echo "🔐 Ajustando permisos de configuración..."
chown root:root "$NGINX_AVAILABLE" > /dev/null 2>&1
chmod 644 "$NGINX_AVAILABLE" > /dev/null 2>&1
ln -sf "$NGINX_AVAILABLE" "$NGINX_ENABLED" > /dev/null 2>&1

echo "🔁 Reiniciando servicios..."
systemctl restart php8.3-fpm > /dev/null 2>&1
systemctl restart nginx > /dev/null 2>&1

echo "✅ Estructura creada y API configurada en: http://${DOMAIN}/api/index.php"
