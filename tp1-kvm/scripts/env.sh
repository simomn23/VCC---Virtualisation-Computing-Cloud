#!/bin/bash
# Variables communes du TP1 KVM/QEMU/libvirt
export PREFIX=ubuntu
export OSVAR=ubuntu24.04
export IMGDIR=/var/lib/libvirt/images
export BOOTDIR=/var/lib/libvirt/boot
export ISO="$BOOTDIR/ubuntu.iso"
export TEMPLATE="$IMGDIR/ubuntu-template-v1.qcow2"
export WORK="$HOME/tp1-kvm"
