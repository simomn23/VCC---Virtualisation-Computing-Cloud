#!/usr/bin/env bash
# Installe les outils, crée l'environnement Python et la clé SSH du TP2.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VENV="${VENV:-$HOME/bd2c/tp2/.venv}"

echo "== Paquets système =="
sudo apt update
sudo apt install -y cloud-image-utils genisoimage python3-venv python3-pip \
  qemu-utils virtinst libvirt-clients

echo "== Dépendances Python =="
if python3 -c "import yaml, jinja2" 2>/dev/null; then
  echo "PyYAML et Jinja2 déjà disponibles (python3 système)"
else
  echo "Création de l'environnement : $VENV"
  python3 -m venv "$VENV"
  "$VENV/bin/pip" install --upgrade pip
  "$VENV/bin/pip" install -r "$ROOT/requirements.txt"
fi

echo "== Clé SSH =="
if [ ! -f "$HOME/.ssh/bd2c_tp2" ]; then
  ssh-keygen -t ed25519 -f "$HOME/.ssh/bd2c_tp2" -N "" -C bd2c-tp2
fi
cat "$HOME/.ssh/bd2c_tp2.pub"
echo "== OK =="
