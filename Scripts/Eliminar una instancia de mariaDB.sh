#!/bin/bash

# ==================== VARIABLES PERSONALIZABLES ====================
PROJECT_NAME="brainhub"
PORT=3000
SERVICE_NAME="mariadb-${PROJECT_NAME}.service"
MYCNF_PATH="/etc/mysql-${PROJECT_NAME}/my.cnf"
SOCKET_DIR="/var/run/mysqld-${PROJECT_NAME}"
LOG_FILE="/var/log/mysql-${PROJECT_NAME}.log"
MYSQL_CONF_DIR="/etc/mysql-${PROJECT_NAME}"
DATA_DIR="/srv/projects/${PROJECT_NAME}/database"
# ===================================================================

echo "[✱] Iniciando eliminación de instancia '${PROJECT_NAME}'..."

if systemctl list-units --full -all | grep -Fq "$SERVICE_NAME"; then
  sudo systemctl stop "$SERVICE_NAME" > /dev/null 2>&1
  sudo systemctl disable "$SERVICE_NAME" > /dev/null 2>&1
  sudo rm -f "/etc/systemd/system/$SERVICE_NAME" > /dev/null 2>&1
  sudo systemctl daemon-reload > /dev/null 2>&1
fi

sudo rm -rf "$MYSQL_CONF_DIR" > /dev/null 2>&1
sudo rm -f "$LOG_FILE" > /dev/null 2>&1
sudo rm -rf "$SOCKET_DIR" > /dev/null 2>&1

if [ -d "$DATA_DIR" ]; then
  echo "[✱] Eliminando solo la base de datos en $DATA_DIR..."
  sudo rm -rf "$DATA_DIR" > /dev/null 2>&1
else
  echo "[✓] Base de datos ya eliminada."
fi

echo "[✔] Instancia '${PROJECT_NAME}' eliminada. El resto del proyecto permanece intacto."