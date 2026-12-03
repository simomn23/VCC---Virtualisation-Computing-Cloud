#!/bin/bash
# TP1 - Étape D : Capture du disque et restauration de ubuntu-restore01
# 1. Copie du disque source éteint
sudo cp /var/lib/libvirt/images/ubuntu-vm01.qcow2 /var/lib/libvirt/images/ubuntu-os-capture-v1.qcow2

# 2. Réimportation sous un nouveau nom sans ISO
sudo virt-install --connect qemu:///system \
  --name ubuntu-restore01 --memory 2048 --vcpus 2 \
  --disk path=/var/lib/libvirt/images/ubuntu-restore01.qcow2,format=qcow2,bus=virtio \
  --import --os-variant ubuntu24.04 \
  --network network=default,model=virtio \
  --graphics vnc,listen=127.0.0.1 \
  --noautoconsole
