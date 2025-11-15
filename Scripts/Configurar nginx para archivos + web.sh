#!/bin/bash

# ===============================
# CONFIGURA TU PROYECTO
# ===============================
PROJECT_NAME="proyecto"
DOMAIN="${PROJECT_NAME}.derwincode.com"
# ===============================

ROOT="/srv/projects/${PROJECT_NAME}"
WEB_ROOT="${ROOT}/web"
DATA_PATH="${ROOT}/data"
PRIVATE_PATH="${DATA_PATH}/private"
CSS_DIR="$WEB_ROOT/css"
JS_DIR="$WEB_ROOT/javascript"
HTML_DIR="$WEB_ROOT/html"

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
mkdir -p "$PRIVATE_PATH"

# ===============================
# Crear archivos básicos
# ===============================
echo "📝 Creando index.html..."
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

echo "📝 Creando CSS y JS..."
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

# ===============================
# Permisos
# ===============================
echo "🔐 Asignando permisos..."

chown -R user:www-data "$WEB_ROOT" "$DATA_PATH"

# Web
find "$WEB_ROOT" -type d -exec chmod 755 {} \;
find "$WEB_ROOT" -type f -exec chmod 644 {} \;

# Data
find "$PRIVATE_PATH" -type d -exec chmod 750 {} \;
find "$PRIVATE_PATH" -type f -exec chmod 640 {} \;

# Permisos de travesía
chmod o+x /srv /srv/projects "$ROOT" "$DATA_PATH" "$PRIVATE_PATH"

# ===============================
# Configurar Nginx
# ===============================
echo "🧹 Limpiando configuración previa..."
rm -f "$NGINX_AVAILABLE" "$NGINX_ENABLED"

echo "📝 Creando nueva configuración Nginx..."
cat <<EOF > "$NGINX_AVAILABLE"
server {
    listen 80;
    server_name ${DOMAIN} www.${DOMAIN};

    # Web (HTML/CSS/JS)
    root ${WEB_ROOT};
    index index.html index.htm;
    autoindex off;

    location / {
        try_files \$uri \$uri/ =404;
    }

    # Archivos públicos, servidos desde private (estructura: /files/ext/id/file)
    location /files/ {
        alias ${PRIVATE_PATH}/;
        try_files \$uri =404;
    }

    # Bloquear archivos ocultos
    location ~ /\. {
        deny all;
        access_log off;
        log_not_found off;
    }
}
EOF

# ===============================
# Activar Nginx
# ===============================
echo "🔗 Activando configuración..."
chown root:root "$NGINX_AVAILABLE"
chmod 644 "$NGINX_AVAILABLE"
ln -sf "$NGINX_AVAILABLE" "$NGINX_ENABLED"

# ===============================
# Reiniciar servicios
# ===============================
echo "🔁 Reiniciando servicios..."
systemctl restart nginx

# ===============================
# Final
# ===============================
echo "✅ Web configurada:       http://${DOMAIN}/"
echo "✅ Archivos accesibles en: http://${DOMAIN}/files/[ext]/[id]/archivo.ext"
