#!/usr/bin/env bash
# Affiche l'état des VM et leurs adresses.
set -euo pipefail
LV="qemu:///system"
VMS=("$@")
if [ ${#VMS[@]} -eq 0 ]; then
  VMS=(bd2c-web bd2c-db bd2c-admin)
fi

sudo virsh -c "$LV" list --all
for vm in "${VMS[@]}"; do
  echo "== $vm"
  sudo virsh -c "$LV" domifaddr "$vm" --source lease || true
  sudo virsh -c "$LV" domifaddr "$vm" --source agent 2>/dev/null || true
done
echo "== Baux DHCP =="
sudo virsh -c "$LV" net-dhcp-leases default
