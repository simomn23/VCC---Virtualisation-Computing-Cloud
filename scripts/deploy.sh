#!/usr/bin/env bash
# Déploie les VM de output/ depuis l'image de base du TP1 + leur seed NoCloud.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASE="${BASE:-/var/lib/libvirt/images/ubuntu-template-v1.qcow2}"
IMG="${IMGDIR:-/var/lib/libvirt/images}"
LV="qemu:///system"
MEM="${MEM:-1024}"
VCPUS="${VCPUS:-2}"
OSVAR="${OSVAR:-ubuntu24.04}"

[ -e "$BASE" ] || { echo "Image de base introuvable : $BASE" >&2; exit 1; }
shopt -s nullglob
found=0

for d in "$ROOT/output"/*/; do
  [ -f "$d/user-data" ] || continue
  found=1
  vm="$(basename "$d")"
  disk="$IMG/$vm.qcow2"
  seed_src="$d/seed.iso"
  seed="$IMG/${vm}-seed.iso"

  if [ -e "$disk" ]; then
    echo "STOP : $disk existe déjà (supprime-le ou utilise scripts/cleanup.sh)" >&2
    exit 1
  fi
  if [ ! -e "$seed_src" ]; then
    echo "STOP : $seed_src absent (lance scripts/build-seed.sh)" >&2
    exit 1
  fi

  echo "== Création de $vm (${MEM} Mio, ${VCPUS} vCPU)"
  sudo cp --reflink=auto "$BASE" "$disk"
  sudo cp "$seed_src" "$seed"
  sudo chmod 644 "$seed"
  sudo virt-install --connect "$LV" --name "$vm" --memory "$MEM" --vcpus "$VCPUS" --import \
    --disk "path=$disk,format=qcow2,bus=virtio" \
    --disk "path=$seed,device=cdrom" \
    --network network=default,model=virtio \
    --channel unix,target_type=virtio,name=org.qemu.guest_agent.0 \
    --os-variant "$OSVAR" --graphics none --noautoconsole
done

[ "$found" -eq 1 ] || { echo "Aucune VM à déployer dans $ROOT/output" >&2; exit 1; }

echo "== Attente du premier démarrage (45 s)"
sleep 45
sudo virsh -c "$LV" list --all
sudo virsh -c "$LV" net-dhcp-leases default
