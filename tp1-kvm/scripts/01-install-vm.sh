#!/bin/bash
# TP1 - Étape B : Installation de ubuntu-vm01 via autoinstall NoCloud
sudo virt-install --connect qemu:///system \
  --name ubuntu-vm01 --memory 2048 --vcpus 2 \
  --disk path=/var/lib/libvirt/images/ubuntu-vm01.qcow2,format=qcow2,bus=virtio \
  --disk path=/var/lib/libvirt/images/seed.iso,device=cdrom \
  --network network=default,model=virtio \
  --os-variant ubuntu24.04 \
  --graphics vnc,listen=127.0.0.1 \
  --noautoconsole
