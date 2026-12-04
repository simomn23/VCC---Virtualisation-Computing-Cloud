#!/bin/bash
# Installation et vérification de KVM / libvirt sur l'hôte WSL Ubuntu
source "$(dirname "$0")/env.sh"

sudo apt update
sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients \
  bridge-utils virtinst qemu-utils genisoimage cloud-image-utils libguestfs-tools

sudo usermod -aG libvirt,kvm "$USER"
sudo systemctl enable --now libvirtd
sudo virsh net-list --all || sudo virsh net-start default

command -v virsh virt-install virt-clone qemu-img virt-sysprep genisoimage
ls -l /dev/kvm
