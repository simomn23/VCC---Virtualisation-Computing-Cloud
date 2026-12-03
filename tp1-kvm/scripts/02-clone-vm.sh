#!/bin/bash
# TP1 - Étape C : Clone complet de ubuntu-vm01 vers ubuntu-vm02
sudo virsh -c qemu:///system shutdown ubuntu-vm01

sudo virt-clone --connect qemu:///system \
  --original ubuntu-vm01 \
  --name ubuntu-vm02 \
  --file /var/lib/libvirt/images/ubuntu-vm02.qcow2
