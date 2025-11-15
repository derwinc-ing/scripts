#!/bin/bash

# Configurar reglas básicas de UFW (firewall)

echo "[+] Configurando políticas por defecto"
sudo ufw default deny incoming > /dev/null 2>&1
sudo ufw default allow outgoing > /dev/null 2>&1

echo "[+] Eliminando permiso de OpenSSH predeterminado (si existe)"
sudo ufw delete allow OpenSSH > /dev/null 2>&1

echo "[+] Permitido acceso SSH solo desde 192.168.1.4"
sudo ufw allow from 192.168.1.4 to any port 22 > /dev/null 2>&1

echo "[+] Permitido tráfico web (HTTP y HTTPS)"
sudo ufw allow 80 > /dev/null 2>&1
sudo ufw allow 443 > /dev/null 2>&1

echo "[+] Habilitando UFW"
sudo ufw --force enable > /dev/null 2>&1

echo "[✓] Configuración de UFW finalizada."