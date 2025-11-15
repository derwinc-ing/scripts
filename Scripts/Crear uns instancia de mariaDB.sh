#!/bin/bash

# ==================== VARIABLES PERSONALIZABLES ====================
PROJECT_NAME="brainhub"
PORT=3000
LOCAL_PASSWORD="JOptionPane0824@$PROJECT_NAME"
REMOTE_IP="192.168.1.4"
SERVER_IP="192.168.1.7"
SSH_USER=$(whoami)
FORCE=0
# ===================================================================

if [[ "$1" == "--force" ]]; then
  FORCE=1
fi

SOCKET_PATH="/var/run/mysqld-${PROJECT_NAME}/mysqld.sock"
MYCNF_PATH="/etc/mysql-${PROJECT_NAME}/my.cnf"
SERVICE_NAME="mariadb-${PROJECT_NAME}.service"
DATA_DIR="/srv/projects/${PROJECT_NAME}/database"

# ===================== VALIDACIONES ================================
if sudo ss -ltnp | grep -q ":${PORT} "; then
  [ "$FORCE" -eq 0 ] && exit 1
fi

if [ "$FORCE" -eq 1 ]; then
  [ -d "/etc/mysql-${PROJECT_NAME}" ] && sudo rm -rf "/etc/mysql-${PROJECT_NAME}"
  if [ -e "/etc/systemd/system/${SERVICE_NAME}" ]; then
    sudo systemctl stop "${SERVICE_NAME}"
    sudo systemctl disable "${SERVICE_NAME}"
    sudo rm "/etc/systemd/system/${SERVICE_NAME}"
  fi
fi

[ -d "/etc/mysql-${PROJECT_NAME}" ] && exit 1
[ -e "/etc/systemd/system/${SERVICE_NAME}" ] && exit 1

# ===================== INICIO DEL SCRIPT ============================

# Crear estructura base
sudo mkdir -p "/srv/projects/${PROJECT_NAME}"
sudo mkdir -p "${DATA_DIR}"

# ✅ Permisos mínimos de travesía para que MariaDB llegue
sudo chmod o+x /srv
sudo chmod o+x /srv/projects
sudo chmod o+x "/srv/projects/${PROJECT_NAME}"

# ✅ Permisos exclusivos para la base de datos
sudo chown -R mysql:mysql "${DATA_DIR}"
sudo chmod 700 "${DATA_DIR}"

# Crear carpetas necesarias
sudo mkdir -p /etc/mysql-${PROJECT_NAME}
sudo mkdir -p /var/run/mysqld-${PROJECT_NAME}
sudo chown mysql:mysql /var/run/mysqld-${PROJECT_NAME}
sudo touch /var/log/mysql-${PROJECT_NAME}.log
sudo chown mysql:mysql /var/log/mysql-${PROJECT_NAME}.log

# ===================== CONFIGURACIÓN ================================
sudo bash -c "cat > ${MYCNF_PATH}" <<EOF
[client]
port        = ${PORT}
socket      = ${SOCKET_PATH}

[mysqld_safe]
socket      = ${SOCKET_PATH}
log-error   = /var/log/mysql-${PROJECT_NAME}.log

[mysqld]
port        = ${PORT}
datadir     = ${DATA_DIR}
socket      = ${SOCKET_PATH}
pid-file    = /var/run/mysqld-${PROJECT_NAME}/mysqld.pid
log-error   = /var/log/mysql-${PROJECT_NAME}.log
bind-address= ${SERVER_IP}
EOF

# ===================== SYSTEMD SERVICE ==============================
sudo bash -c "cat > /etc/systemd/system/${SERVICE_NAME}" <<EOF
[Unit]
Description=MariaDB ${PROJECT_NAME} instance
After=network.target

[Service]
ExecStart=/usr/sbin/mysqld --defaults-file=${MYCNF_PATH}
User=mysql
Group=mysql
LimitNOFILE=5000
Restart=on-failure
TimeoutSec=600
RuntimeDirectory=mysqld-${PROJECT_NAME}
RuntimeDirectoryMode=0755

[Install]
WantedBy=multi-user.target
EOF

# ===================== INICIALIZACIÓN ===============================
sudo mariadb-install-db --user=mysql --basedir=/usr --datadir=${DATA_DIR}

sudo systemctl daemon-reexec
sudo systemctl daemon-reload
sudo systemctl enable ${SERVICE_NAME}
sudo systemctl start ${SERVICE_NAME}

# ===================== ESPERA SOCKET ================================
for i in {1..10}; do
    [ -S "$SOCKET_PATH" ] && break
    sleep 1
done

[ ! -S "$SOCKET_PATH" ] && echo "❌ Error: No se creó el socket ${SOCKET_PATH}" && exit 1

# ===================== CONFIGURACIÓN FINAL ==========================
sudo mariadb --socket="$SOCKET_PATH" <<EOF
DELETE FROM mysql.user WHERE User = '';
DELETE FROM mysql.user WHERE User = 'root';
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db = 'test' OR Db = 'test\\_%';
FLUSH PRIVILEGES;

CREATE USER 'remote'@'${REMOTE_IP}' IDENTIFIED BY '${LOCAL_PASSWORD}';
GRANT ALL PRIVILEGES ON *.* TO 'remote'@'${REMOTE_IP}' WITH GRANT OPTION;
FLUSH PRIVILEGES;

CREATE DATABASE IF NOT EXISTS ${PROJECT_NAME};
CREATE USER '${PROJECT_NAME}'@'localhost' IDENTIFIED BY '${LOCAL_PASSWORD}';
GRANT SELECT, INSERT, UPDATE, DELETE ON ${PROJECT_NAME}.* TO '${PROJECT_NAME}'@'localhost';
FLUSH PRIVILEGES;
EOF

# ===================== FIREWALL ==========================
sudo ufw allow from ${REMOTE_IP} to any port ${PORT} proto tcp

# ===================== VERIFICACIÓN ==========================
if systemctl is-active --quiet ${SERVICE_NAME}; then
    echo "✅ Instancia ${SERVICE_NAME} iniciada correctamente."
else
    echo "❌ Error: La instancia ${SERVICE_NAME} no se inició."
    exit 1
fi

# Reinicia UFW si está activo
if sudo ufw status | grep -q "Status: active"; then
    echo "🔁 Reiniciando UFW..."
    sudo ufw reload
else
    echo "⚠️ UFW está inactivo. Ejecuta 'sudo ufw enable' si deseas activar el firewall."
fi

echo "✅ Configuración finalizada para la instancia '${PROJECT_NAME}' en el puerto ${PORT}."