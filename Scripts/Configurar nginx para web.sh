#!/bin/bash

# ===============================
# Configuración WEB
# ===============================
PROJECT_NAME="proyecto"
DOMAIN="$PROJECT_NAME.derwincode.com"
PROJECT_DIR="/srv/projects/$PROJECT_NAME"
WEB_ROOT="$PROJECT_DIR/web"
CSS_DIR="$WEB_ROOT/css"
JS_DIR="$WEB_ROOT/javascript"
HTML_DIR="$WEB_ROOT/html"

NGINX_AVAILABLE="/etc/nginx/sites-available/${DOMAIN}"
NGINX_ENABLED="/etc/nginx/sites-enabled/${DOMAIN}"

# ===============================
# Crear estructura inicial
# ===============================
echo "📁 Creando estructura de carpetas..."

mkdir -p "$CSS_DIR" "$JS_DIR" "$HTML_DIR"

# Archivo index.html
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

# Archivo index.css
cat <<EOF > "$CSS_DIR/index.css"
/* Estilos iniciales */
body {
    font-family: sans-serif;
    margin: 0;
    padding: 0;
}
EOF

# Archivo index.js
cat <<EOF > "$JS_DIR/index.js"
// Script inicial
console.log("Sitio cargado correctamente.");
EOF

# ===============================
# Configuración Nginx
# ===============================
echo "🧹 Eliminando configuración anterior de ${DOMAIN}..."
rm -f "$NGINX_AVAILABLE" "$NGINX_ENABLED" > /dev/null 2>&1

echo "📝 Creando nueva configuración de Nginx para ${DOMAIN}..."
cat <<EOF > "$NGINX_AVAILABLE"
server {
    listen 80;
    server_name ${DOMAIN} www.${DOMAIN};

    root ${WEB_ROOT};
    index index.html index.htm;

    location / {
        try_files \$uri \$uri/ =404;
    }
}
EOF

echo "🔐 Ajustando permisos de configuración..."
chown root:root "$NGINX_AVAILABLE"
chmod 644 "$NGINX_AVAILABLE"
ln -s "$NGINX_AVAILABLE" "$NGINX_ENABLED" > /dev/null 2>&1

# ===============================
# Permisos y travesía
# ===============================
echo "🔐 Ajustando permisos..."
chown -R user:www-data "$WEB_ROOT"
find "$WEB_ROOT" -type d -exec chmod 755 {} \;
find "$WEB_ROOT" -type f -exec chmod 644 {} \;

chmod o+x /srv /srv/projects "$PROJECT_DIR"

# ===============================
# Reiniciar servicios
# ===============================
echo "🔁 Reiniciando servicios..."
systemctl restart nginx > /dev/null 2>&1

echo "✅ Sitio web configurado con éxito en: http://$DOMAIN/"