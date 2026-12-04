#!/usr/bin/env bash
# Vérifie une VM déployée via SSH.
# Usage : scripts/verify-vm.sh <IP> [utilisateur]
set -euo pipefail
IP="${1:?Usage: $0 <IP> [utilisateur]}"
USER_SSH="${2:-etudiant}"
KEY="${KEY:-$HOME/.ssh/bd2c_tp2}"

ssh -o StrictHostKeyChecking=accept-new -i "$KEY" "$USER_SSH@$IP" '
  echo "=== hostnamectl ==="; hostnamectl
  echo "=== cloud-init status ==="; cloud-init status --long
  echo "=== ip addr ==="; ip -br addr
  echo "=== route ==="; ip route
  echo "=== role ==="; cat /etc/tp2-role
  echo "=== services ==="; systemctl is-active nginx postgresql 2>/dev/null || true
  echo "=== motd ==="; cat /etc/motd
'
