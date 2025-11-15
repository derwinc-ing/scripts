#!/bin/bash

if [[ $EUID -ne 0 ]]; then
   echo "❌ Este script debe ejecutarse como root."
   exit 1
fi

echo "🧹 Eliminando configuración anterior de default..."
rm -f /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default 2>/dev/null

echo "📝 Creando nuevo archivo default con return 404..."
cat <<EOF > /etc/nginx/sites-available/default
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;
    return 404;
}
EOF

echo "🔐 Ajustando permisos..."
chown root:root /etc/nginx/sites-available/default
chmod 644 /etc/nginx/sites-available/default
ln -sf /etc/nginx/sites-available/default /etc/nginx/sites-enabled/

echo "🔁 Reiniciando nginx..."
systemctl restart nginx

echo "✅ Sitio por defecto configurado con return 404."
