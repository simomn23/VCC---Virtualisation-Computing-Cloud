#!/usr/bin/env bash
# Exercice 9 : template généralisé.
# Usage : template_vm.sh build | deploy
#   build  : copie du disque de la source puis virt-sysprep sur la COPIE
#            (source déjà préparée avec inside_vm.sh template)
#   deploy : déploiement de ubuntu-app01 et ubuntu-app02 depuis le template,
#            chacun avec son ISO seed NoCloud (exercice 10)
set -euo pipefail
source "$(dirname "$0")/env.sh"

case "${1:-}" in
build)
  wait_shutdown "$VM"
  refuse_if_exists "$TEMPLATE"
  sudo qemu-img convert -p -f qcow2 -O qcow2 "$DISK" "$TEMPLATE"
  OPS=machine-id,ssh-hostkeys,udev-persistent-net,logfiles,tmp-files,bash-history
  sudo virt-sysprep --list-operations | grep -E "^(machine-id|ssh-hostkeys|udev-persistent-net|logfiles|tmp-files|bash-history)"
  sudo virt-sysprep -a "$TEMPLATE" --operations "$OPS"
  sudo qemu-img check -f qcow2 "$TEMPLATE"
  sudo qemu-img info "$TEMPLATE"
  sudo sha256sum "$TEMPLATE" | tee "$PREUVES/template.sha256"
  SUM=$(cut -d' ' -f1 "$PREUVES/template.sha256")
  cat > "$PREUVES/fiche-template-v1.txt" <<FICHE
FICHE TEMPLATE : ${PREFIX}-template-v1
OS : Ubuntu Server 24.04.5 LTS, x86-64
Date : $(date +%F)
Fichier : $TEMPLATE
Logiciels communs : openssh-server, cloud-init, qemu-guest-agent
Matériel : BIOS, disque VirtIO, réseau VirtIO NAT default, 2 vCPU, 2 Gio
Nettoyage : virt-sysprep ($OPS) + cloud-init clean --logs --seed
Comptes conservés : compte pédagogique "tpuser", usage laboratoire uniquement
Premier démarrage : nom d'hôte, clés SSH hôte, machine-id régénérés (NoCloud)
SHA256 : $SUM
Règle : ne jamais démarrer le template, toujours en faire une copie
FICHE
  cat "$PREUVES/fiche-template-v1.txt"
  ls -lh "$IMGDIR"
  ;;
deploy)
  [ -e "$TEMPLATE" ] || { echo "Template introuvable" >&2; exit 1; }
  for pair in "$APP01:app01" "$APP02:app02"; do
    NAME="${pair%%:*}"; HOST="${pair##*:}"
    D="$IMGDIR/$NAME.qcow2"; SEED="$IMGDIR/$NAME-seed.iso"
    refuse_if_exists "$D"
    [ -e "$SEED" ] || { echo "Seed NoCloud introuvable : $SEED" >&2; exit 1; }
    sudo qemu-img convert -p -f qcow2 -O qcow2 "$TEMPLATE" "$D"
    sudo virt-install --connect "$LV" --name "$NAME" --memory 2048 --vcpus 2 --import \
      --disk "path=$D,format=qcow2,bus=virtio" \
      --disk "path=$SEED,device=cdrom" \
      --network network=default,model=virtio \
      --channel unix,target_type=virtio,name=org.qemu.guest_agent.0 \
      --os-variant "$OSVAR" --graphics none --noautoconsole
    echo ">>> $NAME déployée (hostname attendu : $HOST)"
  done
  echo "Attendre ~60 s puis, dans chaque VM : cloud-init status --long ; hostnamectl ; cat /etc/machine-id"
  virsh_ net-dhcp-leases default
  ;;
*) echo "Usage : $0 build|deploy" >&2; exit 2 ;;
esac
