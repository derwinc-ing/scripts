#!/bin/bash

# ==========================
# CONFIGURA TU PROYECTO
# ==========================
PROJECT_NAME="personal"
DOMAIN="${PROJECT_NAME}.derwincode.com"
# ==========================

ROOT="/srv/projects/${PROJECT_NAME}"
DATA_PATH="${ROOT}/data"
PRIVATE_PATH="${DATA_PATH}/private"
PUBLIC_PATH="${DATA_PATH}/public"
NGINX_AVAILABLE="/etc/nginx/sites-available/${DOMAIN}"
NGINX_ENABLED="/etc/nginx/sites-enabled/${DOMAIN}"

if [[ $EUID -ne 0 ]]; then
    echo "❌ Este script debe ejecutarse como root."
    exit 1
fi

echo "📁 Creando estructura base..."
mkdir -p "$PRIVATE_PATH" "$PUBLIC_PATH"

echo "🔐 Asignando permisos..."
chown -R user:www-data "$DATA_PATH"

# Private
find "$PRIVATE_PATH" -type d -exec chmod 750 {} \;
find "$PRIVATE_PATH" -type f -exec chmod 640 {} \;

# Public
find "$PUBLIC_PATH" -type d -exec chmod 755 {} \;
find "$PUBLIC_PATH" -type f -exec chmod 644 {} \;

# Permisos de travesía
chmod o+x /srv /srv/projects "$ROOT" "$DATA_PATH" "$PRIVATE_PATH" "$PUBLIC_PATH"

echo "📝 Configurando Nginx para servir archivos desde private vía /files/..."
cat <<EOF > "$NGINX_AVAILABLE"
server {
    listen 80;
    server_name ${DOMAIN};

    # Sitio sin root general
    root /var/www/empty;

    # Acceso a archivos por alias
    location /files/ {
        alias ${PRIVATE_PATH}/;
        try_files \$uri =404;

        # Descomenta si deseas forzar descarga en lugar de visualización
        # add_header Content-Disposition "attachment";
    }

    # Seguridad: bloquear archivos ocultos (.git, .env, etc)
    location ~ /\. {
        deny all;
        access_log off;
        log_not_found off;
    }

    # Todo lo demás devuelve 404
    location / {
        return 404;
    }
}
EOF

echo "🔗 Habilitando configuración..."
chown root:root "$NGINX_AVAILABLE"
chmod 644 "$NGINX_AVAILABLE"
ln -sf "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "🔁 Reiniciando servicios..."
systemctl restart nginx

echo "✅ Estructura creada y Nginx configurado"
echo "✅ Archivos reales se guardan en: ${PRIVATE_PATH}"
echo "✅ Acceso público en: http://${DOMAIN}/files/[tipo]/[id]/archivo.ext"
