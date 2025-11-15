#!/bin/bash

echo "[+] Actualizando el sistema..."
sudo apt update > /dev/null 2>&1 && sudo apt full-upgrade -y > /dev/null 2>&1

echo "[+] Instalando herramientas básicas..."
sudo apt install -y nano curl wget net-tools fail2ban file > /dev/null 2>&1

echo "[+] Instalando MariaDB, Nginx y PHP..."
sudo apt install -y mariadb-server nginx php-fpm php-mysql php-zip php-cli unzip git > /dev/null 2>&1

# ------------------------
# Instalando cURL para PHP
# ------------------------
echo "[+] Instalando y habilitando cURL para PHP..."
sudo apt install -y php-curl > /dev/null 2>&1

# Verificar que cURL está habilitado
php -m | grep -i curl > /dev/null 2>&1

if [ $? -eq 0 ]; then
    echo "[✓] cURL habilitado correctamente en PHP"
else
    echo "[✗] Error: No se pudo habilitar cURL en PHP"
    exit 1
fi

echo "[+] Instalando Certbot para certificados HTTPS con Nginx..."
sudo apt install -y certbot python3-certbot-nginx > /dev/null 2>&1

echo "[+] Instalando UFW (Firewall)..."
sudo apt install -y ufw > /dev/null 2>&1

echo "[+] Instalando Snap (para NGROK)..."
sudo apt install -y snapd > /dev/null 2>&1
sudo snap install core > /dev/null 2>&1
sudo snap refresh core > /dev/null 2>&1

echo "[+] Instalando NGROK desde Snap..."
sudo snap install ngrok > /dev/null 2>&1

echo "[+] Instalando Composer..."
EXPECTED_SIGNATURE="$(wget -q -O - https://composer.github.io/installer.sig)"
php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');" > /dev/null 2>&1
ACTUAL_SIGNATURE="$(php -r "echo hash_file('sha384', 'composer-setup.php');")"

if [ "$EXPECTED_SIGNATURE" = "$ACTUAL_SIGNATURE" ]; then
    php composer-setup.php --quiet
    sudo mv composer.phar /usr/local/bin/composer
    echo "[✓] Composer instalado correctamente"
else
    echo "[✗] Error: firma de Composer no válida"
    rm composer-setup.php
    exit 1
fi
rm composer-setup.php

# ----------------------------------------
# LIMPIEZA DEL SISTEMA
# ----------------------------------------
echo "[+] Limpiando el sistema..."
sudo apt autoremove -y > /dev/null 2>&1
sudo apt autoclean -y > /dev/null 2>&1
sudo apt clean > /dev/null 2>&1
sudo journalctl --vacuum-time=5d > /dev/null 2>&1

echo "[✓] Limpieza completada"
echo "[✓] Sistema configurado correctamente con stack web LEMP + seguridad + NGROK + Composer + utilidades como 'file'."
