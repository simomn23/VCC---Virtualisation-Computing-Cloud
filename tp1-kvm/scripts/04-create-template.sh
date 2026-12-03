#!/bin/bash
# TP1 - Étape E : Création du template généralisé ubuntu-template-v1.qcow2
# 1. Copie de sauvegarde
sudo cp /var/lib/libvirt/images/ubuntu-vm01.qcow2 /var/lib/libvirt/images/ubuntu-template-v1.qcow2

# 2. Nettoyage cloud-init et sysprep (6 opérations)
sudo cloud-init clean --logs --seed
sudo virt-sysprep -a /var/lib/libvirt/images/ubuntu-template-v1.qcow2 \
  --operations machine-id,ssh-hostkeys,udev-net-rules,user-accounts,lvm-uuids,tmp-files
