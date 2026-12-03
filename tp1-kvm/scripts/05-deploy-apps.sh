#!/bin/bash
# TP1 - Étape F : Déploiement multi-instance (app01 et app02) à partir du template
for VM in ubuntu-app01 ubuntu-app02; do
  sudo cp /var/lib/libvirt/images/ubuntu-template-v1.qcow2 /var/lib/libvirt/images/${VM}.qcow2
  sudo virt-install --connect qemu:///system \
    --name ${VM} --memory 2048 --vcpus 2 \
    --disk path=/var/lib/libvirt/images/${VM}.qcow2,format=qcow2,bus=virtio \
    --disk path=/var/lib/libvirt/images/${VM}-seed.iso,device=cdrom \
    --network network=default,model=virtio \
    --os-variant ubuntu24.04 \
    --graphics none --noautoconsole
done
