#!/bin/bash
INTERFAZ=$(ip -o link show | awk -F': ' '/state UP/ && $2 !~ /lo/ {print $2}' | head -n1)

if [ -z "$INTERFAZ" ]; then
    echo "[X] No se detectó ninguna interfaz Ethernet activa con conexión."
    exit 1
fi

IP_LOCAL="192.168.1.7/24"
GATEWAY="192.168.1.1"
DNS1="8.8.8.8"
DNS2="8.8.4.4"
ARCHIVO="/etc/netplan/01-netcfg.yaml"

echo "[+] Configurando IP estática para la interfaz $INTERFAZ..."

sudo tee $ARCHIVO > /dev/null <<EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    $INTERFAZ:
      dhcp4: no
      addresses:
        - $IP_LOCAL
      routes:
        - to: 0.0.0.0/0
          via: $GATEWAY
      nameservers:
        addresses:
          - $DNS1
          - $DNS2
EOF

sudo chmod 600 $ARCHIVO > /dev/null 2>&1

if [ -f /etc/netplan/50-cloud-init.yaml ]; then
    echo "[+] Eliminando configuración previa de cloud-init..."
    sudo rm /etc/netplan/50-cloud-init.yaml > /dev/null 2>&1
fi

echo "[+] Aplicando nueva configuración de red..."
sudo netplan apply > /dev/null 2>&1

echo "[✓] IP estática configurada correctamente como $IP_LOCAL en $INTERFAZ"