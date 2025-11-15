#!/bin/bash

BASE_DIR="/srv/projects"
USER_NAME="user"
GROUP_NAME="www-data"

if [[ $EUID -ne 0 ]]; then
    echo "❌ Este script debe ejecutarse como root."
    exit 1
fi

echo "🔧 Ajustando permisos base..."
chmod o+x /srv
chmod o+x "$BASE_DIR"
chown "$USER_NAME:$USER_NAME" "$BASE_DIR"
chmod 755 "$BASE_DIR"

echo "🔍 Procesando todos los proyectos en ${BASE_DIR}..."

for PROJECT_PATH in "$BASE_DIR"/*; do
    [ -d "$PROJECT_PATH" ] || continue

    PROJECT_NAME=$(basename "$PROJECT_PATH")
    echo -e "\n🔧 Proyecto: $PROJECT_NAME"

    # ========== General ==========
    chmod 755 "$PROJECT_PATH"
    chown "$USER_NAME:$USER_NAME" "$PROJECT_PATH"

    # ========== Web ==========
    if [ -d "$PROJECT_PATH/web" ]; then
        echo "🌐 Ajustando permisos de web/"
        chown -R "$USER_NAME:$GROUP_NAME" "$PROJECT_PATH/web"
        find "$PROJECT_PATH/web" -type d -exec chmod 755 {} \;
        find "$PROJECT_PATH/web" -type f -exec chmod 644 {} \;
    fi

    # ========== API ==========
    if [ -d "$PROJECT_PATH/api" ]; then
        echo "🧩 Ajustando permisos de api/"
        chown -R "$USER_NAME:$GROUP_NAME" "$PROJECT_PATH/api"
        find "$PROJECT_PATH/api" -type d -exec chmod 755 {} \;
        find "$PROJECT_PATH/api" -type f -exec chmod 644 {} \;
    fi

    # ========== DATA ==========
    if [ -d "$PROJECT_PATH/data" ]; then
        echo "📦 Ajustando permisos de data/"
        chown -R "$USER_NAME:$USER_NAME" "$PROJECT_PATH/data"
        chmod 755 "$PROJECT_PATH/data"

        # Carpetas privadas
        if [ -d "$PROJECT_PATH/data/private" ]; then
            echo "🔐 Ajustando data/private/"
            find "$PROJECT_PATH/data/private" -type d -exec chmod 750 {} \;
            find "$PROJECT_PATH/data/private" -type f -exec chmod 640 {} \;
        fi

        # Carpetas públicas
        if [ -d "$PROJECT_PATH/data/public" ]; then
            echo "📂 Ajustando data/public/"
            find "$PROJECT_PATH/data/public" -type d -exec chmod 755 {} \;
            find "$PROJECT_PATH/data/public" -type f -exec chmod 644 {} \;
        fi
    fi

    # ========== Database ==========
    if [ -d "$PROJECT_PATH/database" ]; then
        echo "🗄️ Protegiendo database/"
        chown -R mysql:mysql "$PROJECT_PATH/database"
        chmod -R 700 "$PROJECT_PATH/database"
    fi

    # ========== Travesía de ejecución (x para navegación) ==========
    for folder in "$PROJECT_PATH" "$PROJECT_PATH/web" "$PROJECT_PATH/api" "$PROJECT_PATH/data" "$PROJECT_PATH/data/private" "$PROJECT_PATH/data/public"; do
        [ -d "$folder" ] && chmod o+x "$folder"
    done
done

echo -e "\n✅ Permisos ajustados correctamente en todos los proyectos."