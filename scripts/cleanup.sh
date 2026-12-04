#!/usr/bin/env bash
# Détruit et supprime les VM de test (disques + seeds).
set -euo pipefail
LV="qemu:///system"
VMS=("$@")
if [ ${#VMS[@]} -eq 0 ]; then
  VMS=(bd2c-web bd2c-db bd2c-admin)
fi

for vm in "${VMS[@]}"; do
  echo "== Suppression de $vm"
  sudo virsh -c "$LV" destroy "$vm" 2>/dev/null || true
  sudo virsh -c "$LV" undefine "$vm" --remove-all-storage 2>/dev/null || true
  sudo rm -f "/var/lib/libvirt/images/$vm-seed.iso"
done
sudo virsh -c "$LV" list --all
