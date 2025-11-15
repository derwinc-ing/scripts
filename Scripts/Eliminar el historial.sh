#!/bin/bash
echo "[+] Limpiando historial del usuario actual"
history -c > /dev/null 2>&1 && history -w > /dev/null 2>&1
rm -f ~/.bash_history > /dev/null 2>&1

echo "[+] Deshabilitando historial para el usuario actual"
{
  echo 'export HISTFILE=/dev/null'
  echo 'export HISTSIZE=0'
  echo 'export HISTFILESIZE=0'
} >> ~/.bashrc
source ~/.bashrc > /dev/null 2>&1

echo "[+] Aplicando configuración para root"
sudo bash -c '
  history -c > /dev/null 2>&1 && history -w > /dev/null 2>&1
  rm -f /root/.bash_history > /dev/null 2>&1
  echo "export HISTFILE=/dev/null" >> /root/.bashrc
  echo "export HISTSIZE=0" >> /root/.bashrc
  echo "export HISTFILESIZE=0" >> /root/.bashrc
  source /root/.bashrc > /dev/null 2>&1
'

echo "[✓] Historial limpiado y deshabilitado correctamente."