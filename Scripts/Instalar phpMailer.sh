#!/bin/bash

PROYECTO_PATH="/srv/projects/brainhub/api"

echo "[+] Instalando PHPMailer en $PROYECTO_PATH ..."
mkdir -p "$PROYECTO_PATH"
cd "$PROYECTO_PATH" || exit 1

export COMPOSER_ALLOW_SUPERUSER=1

composer require phpmailer/phpmailer --no-interaction > /dev/null 2>&1

echo "[✓] PHPMailer instalado en $PROYECTO_PATH/vendor"