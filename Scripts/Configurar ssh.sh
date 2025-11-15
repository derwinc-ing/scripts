#!/bin/bash
USUARIO="user"

echo "[+] Configurando archivo sshd_config..."

SSH_CONFIG="/etc/ssh/sshd_config"

sudo rm -f "$SSH_CONFIG" > /dev/null 2>&1

sudo tee "$SSH_CONFIG" > /dev/null <<EOL
PubkeyAuthentication yes
PasswordAuthentication no
ChallengeResponseAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
AllowUsers $USUARIO
LoginGraceTime 30
MaxAuthTries 3
X11Forwarding yes
PrintMotd no
AcceptEnv LANG LC_*
Subsystem sftp /usr/lib/openssh/sftp-server
EOL

echo "[+] Reiniciando el servicio SSH..."
sudo systemctl restart ssh > /dev/null 2>&1

echo "[✓] Configuración de SSH segura completada."