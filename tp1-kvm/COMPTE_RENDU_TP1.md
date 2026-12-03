# Compte rendu — TP n° 1 : Virtualisation avec KVM/QEMU et libvirt

Nom : **Mohammed**  Date : **26 novembre 2026**

Parcours choisi : **Ubuntu** (hôte WSL2 Ubuntu 26.04 LTS, VM invitée **Ubuntu 24.04.5 LTS Server** installée)

---

## 1. Description du poste hôte (déjà relevé)

| Élément | Valeur observée |
|---|---|
| OS physique | Windows 11 Famille, build 26300 |
| Environnement de travail | WSL2, Ubuntu 26.04 LTS |
| Processeur | Intel Core i7-13620H, 10 cœurs / 16 threads |
| RAM | 16 Go (15,6 Go visibles) |
| Espace libre | ~954 Go |
| Comptes / groupes | `mohammed`, groupes `sudo`, `libvirt`, `kvm` |
| ISO utilisée | `ubuntu-24.04.5-live-server-amd64.iso`, SHA256 `97f3d7ffb032c3eb3b23d2c8be9cc76e60c2c1f2c0146ba5ba9fe01cafae0fd8` (`OK`), copiée dans `/var/lib/libvirt/boot/ubuntu.iso` |

## 2. Diagnostic KVM / libvirt (Partie A)

Commandes exécutées (dans le terminal **Ubuntu WSL**) :

```bash
uname -m
grep -m1 model /proc/cpuinfo
grep -c vmx /proc/cpuinfo
grep kvm /proc/modules
ls -l /dev/kvm
df -h /var/lib/libvirt
command -v virsh virt-install virt-clone qemu-img virt-sysprep genisoimage cloud-init
virsh -c qemu:///system list --all
virsh -c qemu:///system net-list --all
```

Résultats observés :

- architecture : `x86_64`
- CPU : Intel Core i7-13620H (modèle 186), 10 cœurs / 16 threads
- compteur `vmx` : **32** (la virtualisation matérielle est bien exposée dans WSL2)
- modules KVM chargés : `kvm_intel`, `kvm`, `irqbypass`
- `/dev/kvm` : `crw-rw---- 1 root kvm 10, 232` → présent et utilisable
- espace dans `/var/lib/libvirt` : `1007G`, `14G` utilisés, **943G libres** (2 %)
- outils disponibles : `virsh`, `virt-install`, `virt-clone`, `qemu-img`, `virt-sysprep`, `genisoimage`, `cloud-init` (tous dans `/usr/bin`)
- connexion `qemu:///system` : OK, réseau `default` **actif** et en démarrage automatique

Réponses aux questions : KVM est le moteur noyau, QEMU crée la machine virtuelle, libvirt gère et stocke la configuration XML, `virsh` pilote libvirt. Ici KVM fonctionne en mode imbriqué dans WSL2, ce qui est valable pour le TP.

✅ Validation A : environnement conforme — virtualisation matérielle, `/dev/kvm`, modules et outils présents, libvirtd actif.

## 3. Création et administration de la VM (Partie B)

**B1 = exercice 3 ✅** : ISO Ubuntu 24.04.5 vérifiée (SHA256 `OK`) et copiée dans `/var/lib/libvirt/boot/ubuntu.iso` ; réseau libvirt `default` actif.

**B2 = exercice 4 (création) ✅** : domaine `ubuntu-vm01` créé avec :

```bash
virt-install --name ubuntu-vm01 \
  --memory 2048 --vcpus 2 \
  --disk path=/var/lib/libvirt/images/ubuntu-vm01.qcow2,size=15,format=qcow2,bus=virtio \
  --cdrom /var/lib/libvirt/boot/ubuntu.iso \
  --os-variant ubuntu24.04 \
  --network network=default,model=virtio \
  --graphics vnc,listen=127.0.0.1 \
  --channel unix,mode=create,source_path=/var/lib/libvirt/qemu/channel/target/ubuntu-vm01/org.qemu.guest_agent.0
```

> `virt-install` affiche un avertissement : 2048 MiB est inférieur aux 3072 MiB recommandés pour `ubuntu24.04`. On conserve **2048 Mio** car c’est la valeur imposée par le TP.

**B3 = exercice 4 (installation) ✅** : installation terminée après réparation (voir §10). La VM démarre maintenant sur le système installé.

- hostname dans la VM : `srv-source`
- utilisateur local conservé : `tpuser` (mot de passe du TP), connecté sur `tty1`
- SSH : serveur `openssh-server` installé, port 22 ouvert
- adresse IP : **192.168.122.129/24**, obtenue par `virsh domifaddr ubuntu-vm01` (MAC `52:54:00:84:6e:a9`, interface hôte `vnet1` selon la dernière vérification)
- écran vérifié par VNC/OCR : `Ubuntu 24.04.5 LTS srv-source tty1` puis `srv-source login:`
**B4 = exercice 5 (administration depuis l’hôte) ✅**

```bash
VM=ubuntu-vm01
virsh -c qemu:///system dominfo "$VM"
virsh -c qemu:///system domblklist "$VM"
virsh -c qemu:///system domiflist "$VM"
virsh -c qemu:///system dumpxml "$VM" > "$HOME/tp1-kvm/preuves/source.xml"
```

Résultats : UUID `952d53c8-436c-4aa1-9b03-f78156f985c0`, 2 vCPU, `2097152 KiB` (2048 Mio), `Persistent: yes`, disque `vda` = `/var/lib/libvirt/images/ubuntu-vm01.qcow2`, interface `vnet1` sur le réseau `default`, modèle `virtio`, MAC `52:54:00:84:6e:a9`. Preuve enregistrée : `preuves/source.xml` (226 lignes).

**B5 = exercice 5 (invité) ✅** : `cloud-init` (26.2), `qemu-guest-agent` (8.2.2) et `openssh-server` (9.6p1) installés. Fichier témoin créé : `/opt/tp1/version.txt` contient `v1`.

**B6 = exercice 5 (cycle de vie) ✅** : `virsh shutdown ubuntu-vm01` → état `shut off` en moins de 20 s, puis `virsh start ubuntu-vm01` → `running`. Après redémarrage : IP `192.168.122.129/24` conservée, port SSH 22 ouvert, canal `org.qemu.guest_agent.0` à l’état `connected` et `guest-ping` répond `{"return":{}}`.

Réponses aux 5 questions de la partie B :

1. **`shutdown` vs `destroy`** : `shutdown` demande un arrêt propre via ACPI (le système se ferme normalement) ; `destroy` coupe brutalement la VM, comme si on débranchait l’alimentation. On vérifie toujours l’état `shut off` avec `virsh domstate` avant la suite.
2. **`virsh undefine`** : supprime la **configuration** du domaine (son XML) de libvirt. Par défaut, le disque n’est pas supprimé ; il faut `--remove-all-storage` pour cela.
3. **Intérêt de VirtIO** : ce sont des périphériques « para-virtualisés » : le noyau invité sait qu’il est dans une VM et dialogue directement avec l’hyperviseur. Résultat : de meilleures performances pour le disque (`vda`) et la carte réseau (`virtio`) par rapport à une émulation complète.
4. **Où est stockée la configuration XML ?** : dans `/etc/libvirt/qemu/ubuntu-vm01.xml`. On la consulte avec `virsh dumpxml ubuntu-vm01`, et on en garde une copie dans `preuves/source.xml`.
5. **Pourquoi vérifier l’état avant de copier/convertir un disque ?** : parce qu’un disque utilisé par une VM en cours d’exécution peut être modifié pendant la copie. On attend donc `shut off` avant tout `qemu-img`, `virt-clone` ou `virt-sysprep`.

✅ Validation B : **complète** — exercices 3, 4 et 5 terminés. La VM est opérationnelle et prête pour le clone (partie C).

## 4. Clone complet et identités (Partie C = exercice 6)

**C1 ✅** : arrêt propre de la source (`virsh shutdown ubuntu-vm01`), état `shut off` confirmé.

**C2 ✅** : création du clone :

```bash
virt-clone --original ubuntu-vm01 --name ubuntu-vm02 \
  --file /var/lib/libvirt/images/ubuntu-vm02.qcow2
# → Allocating 'ubuntu-vm02.qcow2' | 15 GB | 00:12
# → Clone 'ubuntu-vm02' created successfully.
```

**C3 ✅** : `virsh start ubuntu-vm02` → `Domain 'ubuntu-vm02' started`.

**C4 ✅** : `virsh domifaddr ubuntu-vm02` → `vnet0`, MAC `52:54:00:fa:cd:c9`, IP `192.168.122.129/24`.

**C5 ✅** : identités relevées à l'intérieur du clone via SSH (`ssh tpuser@192.168.122.129`).

| Élément | Source `ubuntu-vm01` | Clone `ubuntu-vm02` | Identique ? | Interprétation |
|---|---|---|---|---|
| Nom libvirt | `ubuntu-vm01` | `ubuntu-vm02` | non | renommé par `virt-clone` |
| UUID libvirt | `952d53c8-436c-4aa1-9b03-f78156f985c0` | `d37c7ef1-9442-4830-bfed-7257edb31b9f` | non | régénéré par libvirt |
| Disque | `ubuntu-vm01.qcow2` | `ubuntu-vm02.qcow2` | non | fichier qcow2 distinct |
| Adresse MAC | `52:54:00:84:6e:a9` | `52:54:00:fa:cd:c9` | non | régénérée par libvirt |
| Adresse IP | `192.168.122.129/24` | `192.168.122.129/24` | oui, à des moments différents | DHCP : la même IP est réattribuée quand l'autre VM est éteinte |
| Hostname Linux | `srv-source` | `srv-source` | oui | copié tel quel dans le disque |
| machine-id | `952d53c8436c4aa19b03f78156f985c0` | `952d53c8436c4aa19b03f78156f985c0` | oui | copié tel quel |
| Empreinte clé SSH hôte | ECDSA `C2oimJb2wyMUQXDggl/mDbsd+H/i6WytRoE/zro7UGk`, ED25519 `ErgGvS6aYhrNx9p+PX/KmEn1IhXAbrgDUhT+AENY2Wo`, RSA `WGuul5KCIeGmZd/bblDQwe4XgVPa0GwHgJr13l4b1VY` | identiques | oui | clés copiées telles quelles |
| `/opt/tp1/version.txt` | `v1` | `v1` | oui | fichier témoin copié |
| `/opt/tp1/clone.txt` | absent | présent (`clone`) | non | prouve l'indépendance des disques |

**C6 ✅ — test d'indépendance :** dans le clone, `echo "clone" | sudo tee /opt/tp1/clone.txt` crée le fichier. Après extinction du clone (`shutdown ubuntu-vm02`, état `shut off`) et redémarrage de la source, `ls -l /opt/tp1/` sur la source affiche uniquement `version.txt` : le fichier `clone.txt` n'existe pas dans la source. Les deux VM utilisent donc bien des disques séparés.

Réponses aux 4 questions du clone :

1. **Ce que libvirt change automatiquement** : le nom du domaine, son UUID, son adresse MAC et le chemin du disque. Ce sont des identifiants de l'hyperviseur : deux VM ne peuvent pas les partager.
2. **Ce qui reste identique** : tout le contenu du disque, donc hostname, machine-id, clés SSH hôte et fichiers. `virt-clone` fait une copie bit à bit : il ne « réinitialise » pas le système invité.
3. **Pourquoi faut-il changer ces identités** : si deux VM ont la même MAC, le DHCP peut attribuer la même IP et créer un conflit ; si elles ont le même machine-id ou les mêmes clés SSH, les outils de gestion et les clients SSH ne peuvent plus les distinguer.
4. **Comment prouver l'indépendance des disques** : modifier un fichier dans le clone puis vérifier qu'il n'apparaît pas dans la source. Ici `clone.txt` présent seulement dans le clone, ce qui confirme que les deux qcow2 sont bien distincts.

✅ Validation C : **complète** — exercice 6 terminé. Clone créé, démarré, identités comparées et indépendance des disques prouvée. Clone arrêté avant la Partie D.

## 5. Image d'OS et réimportation (Partie D = exercices 7 et 8)

### D1 = exercice 7 — capture de l'image ✅

La source étant `shut off`, la capture est faite avec :

```bash
sudo qemu-img convert -p -f qcow2 -O qcow2 \
  /var/lib/libvirt/images/ubuntu-vm01.qcow2 \
  /var/lib/libvirt/images/ubuntu-os-capture-v1.qcow2
# → (100.00/100%)
```

`sudo` est nécessaire car `/var/lib/libvirt/images` appartient à `root` : l'utilisateur peut lire le disque source mais pas créer de fichier dans ce dossier.

Fiche de l'image `ubuntu-os-capture-v1.qcow2` :

- distribution / version / architecture : **Ubuntu 24.04.5 LTS Server, x86_64** (noyau `6.8.0-151-generic`)
- date et identifiant de version : capture du **26/11/2026** ; identifiant `24.04.5 LTS` (Noble Numbat)
- format et capacité : **qcow2**, `virtual size: 15 GiB (16106127360 bytes)`, `disk size: 3.56 GiB (3819569152 bytes)`, `cluster_size: 65536`, `compat: 1.1` → thinner provisioning : 3,56 Gio occupés pour 15 Gio virtuels
- logiciels installés et rôle prévu : `cloud-init` 26.2, `qemu-guest-agent` 8.2.2, `openssh-server` 9.6p1 ; rôle = **image d'OS de référence** servant de base à la réimportation (exercice 8), puis au template (partie E)
- firmware / contrôleurs / réseau : firmware **BIOS**, disque `vda` sur contrôleur **virtio**, carte réseau **virtio** sur le réseau libvirt `default` (NAT), MAC de la source `52:54:00:84:6e:a9`
- somme de contrôle : `5f0b7e41679201ebd2aa470e1fedaba6af7b1967748e8cbe4fe59ec256eb7ef5`
- statut : **capture non généralisée** (identités conservées volontairement)
- comptes et données présents : comptes `root` et `tpuser` (mot de passe du TP), hostname `srv-source`, `machine-id` `952d53c8436c4aa19b03f78156f985c0`, clés SSH hôte conservées, `/opt/tp1/version.txt` = `v1`
- procédure de réimportation prévue : faire une **copie de travail** `ubuntu-restore01.qcow2`, puis `virt-install --import` sans ISO, avec 2 vCPU, 2048 Mio, bus `virtio` et réseau `default`

Vérification d'intégrité :

```bash
qemu-img info /var/lib/libvirt/images/ubuntu-os-capture-v1.qcow2
# file format: qcow2 / virtual size: 15 GiB / disk size: 3.56 GiB
# aucune ligne "backing file" → image autonome
qemu-img check /var/lib/libvirt/images/ubuntu-os-capture-v1.qcow2
# No errors were found on the image.
# 58260/245760 = 23.71% allocated, 0.00% fragmented, 0.00% compressed clusters
sha256sum /var/lib/libvirt/images/ubuntu-os-capture-v1.qcow2
# 5f0b7e41679201ebd2aa470e1fedaba6af7b1967748e8cbe4fe59ec256eb7ef5
```

✅ Validation D1 : l'image est une vraie image d'OS autonome (sans backing file), saine et dactylographiée par son empreinte. Aucune VM n'a été allumée pendant la capture.

### D2 = exercice 8 — réimportation ✅

**D2a ✅** : copie de travail de l'image (on ne touche jamais à l'original) :

```bash
sudo cp /var/lib/libvirt/images/ubuntu-os-capture-v1.qcow2 \
  /var/lib/libvirt/images/ubuntu-restore01.qcow2
```

**D2b ✅** : création de la VM **sans ISO** :

```bash
virt-install --name ubuntu-restore01 --memory 2048 --vcpus 2 \
  --disk path=/var/lib/libvirt/images/ubuntu-restore01.qcow2,format=qcow2,bus=virtio \
  --import --os-variant ubuntu24.04 \
  --network network=default,model=virtio \
  --graphics vnc,listen=127.0.0.1
```

Le 1ᵉʳ essai a échoué car le réseau `default` était inactif après le redémarrage de WSL : `ERROR Requested operation is not valid: network 'default' is not active`. Correction : `virsh -c qemu:///system net-start default` → `Network default started`, puis relance réussie (`Creating domain...`) et état `running`.

**D2c ✅** : `virsh domifaddr ubuntu-restore01` → interface `vnet0`, MAC `52:54:00:2d:7e:08`, IP **`192.168.122.162/24`**. L'IP diffère de celle de la source car la MAC de la nouvelle VM est différente.

**D2d ✅** : connexion SSH `ssh tpuser@192.168.122.162` (mot de passe `tpuser`), puis vérifications dans la VM restaurée :

```bash
cat /etc/os-release | head -5
cat /opt/tp1/version.txt
hostnamectl --static
cat /etc/machine-id
```

Résultats relevés :

```
PRETTY_NAME="Ubuntu 24.04.5 LTS"
NAME="Ubuntu"
VERSION_ID="24.04"
VERSION="24.04.5 LTS (Noble Numbat)"
VERSION_CODENAME=noble
---
v1
srv-source
952d53c8436c4aa19b03f78156f985c0
```

L'empreinte SSH ED25519 présentée à la connexion était `SHA256:ErgGvS6aYhrNx9p+PX/KmEn1IhXAbrgDUhT+AENY2Wo`, identique à celle relevée en C5 : l'image n'a donc pas été généralisée, ce qui est conforme à l'énoncé.

Variantes par rapport à la commande du PDF (sans incidence sur la validation) :

| Élément | Manip du prof | Manip effectuée | Impact |
|---|---|---|---|
| Copie de travail | `sudo qemu-img convert … "$CAPTURE" "$IMGDIR/$RESTORE.qcow2"` | `sudo cp …` | Même résultat : disque indépendant |
| Console | `--noautoconsole` | absent | `virt-viewer` s'est ouvert et a attendu ; contourné en ouvrant une 2ᵉ fenêtre tmux |
| Agent invité | `--channel … org.qemu.guest_agent.0` | absent | Pas nécessaire pour vérifier `version.txt` |

**Récapitulatif mission par mission (exercices 7 et 8) :**

| Attendu de l'énoncé | Commande / action | Résultat relevé | État |
|---|---|---|---|
| Ne pas copier un disque pendant que la VM tourne | `shutdown ubuntu-vm01` puis `domstate` | `shut off` | ✅ |
| Créer une image avec un nouveau nom | `sudo qemu-img convert … ubuntu-os-capture-v1.qcow2` | `(100.00/100%)`, fichier créé | ✅ |
| Identifier le format et la capacité | `qemu-img info` | `qcow2`, 15 GiB virtuels, 3,56 GiB réels, pas de `backing file` | ✅ |
| Contrôler l'intégrité | `qemu-img check` | `No errors were found on the image.` | ✅ |
| Documenter par une empreinte | `sha256sum` | `5f0b7e41679201ebd2aa470e1fedaba6af7b1967748e8cbe4fe59ec256eb7ef5` | ✅ |
| Remplir la fiche de l'image | compte rendu §5 | distribution, firmware BIOS, VirtIO, réseau `default`, comptes, statut non généralisé | ✅ |
| Ne pas démarrer l'image d'archive directement | `sudo cp … ubuntu-restore01.qcow2` | copie de travail distincte | ✅ |
| Réimporter sans ISO | `virt-install … --import` | `Creating domain...`, état `running` | ✅ |
| Conserver le même firmware que la source | BIOS conservé (pas de `--boot uefi`) | cohérent avec `ubuntu-vm01` | ✅ |
| Rallumer le réseau si nécessaire | `net-start default` | `Network default started` | ✅ |
| Retrouver le système et le fichier témoin | SSH + `cat` | Ubuntu 24.04.5 LTS, `v1` | ✅ |
| Relever hostname et machine-id | `hostnamectl --static`, `cat /etc/machine-id` | `srv-source`, `952d53c8…985c0` | ✅ |
| Arrêter la VM après vérification | `virsh shutdown ubuntu-restore01` | `shut off` | ✅ |

Réponses aux 4 questions de l'exercice 8 :

1. **`--import` remplace l'ISO** parce que le disque contient déjà un système installé : la capture est un OS complet. Une installation depuis ISO réinstallerait le système et écraserait le fichier témoin. Avec `--import`, libvirt démarre directement sur le disque existant — la preuve est qu'on obtient Ubuntu 24.04.5 et `version.txt = v1` sans avoir fourni d'ISO.
2. **Une image d'OS, pas un QCOW2 vide** : la capture contient les partitions, le noyau `6.8.0-151-generic`, GRUB, `/etc`, les comptes `root`/`tpuser` et `/opt/tp1/version.txt`. Elle occupe 3,56 Gio, passe `qemu-img check` et démarre seule. Un QCOW2 vide n'a aucun système et ne peut pas démarrer (c'est le disque créé en B2 avant installation).
3. **Si plusieurs disques / NVRAM UEFI / TPM** : il faudrait déclarer chaque disque avec son propre `--disk` (en respectant l'ordre et le contrôleur), fournir la **NVRAM UEFI** et garder le même mode de firmware que la source (`--boot uefi` + fichier NVRAM associé), et configurer le **TPM** (backend et son état). On ne peut pas supposer que le seul disque suffit : le firmware et le TPM portent une configuration hors du disque.
4. **Ne pas lancer plusieurs copies non généralisées en production** : elles partagent le même hostname, le même `machine-id`, les mêmes clés SSH hôte et les mêmes comptes/données. Les outils ne peuvent plus les distinguer, les clients SSH voient la même identité, et cloud-init ne peut pas personnaliser chaque instance. Il faut généraliser (`virt-sysprep` / `cloud-init clean`) ou partir d'un template (Partie E).

✅ Validation D : **image d'OS créée, contrôlée, documentée et testée** par le démarrage d'une nouvelle VM sans installation interactive. Le système retrouve `version.txt = v1`. Conforme à l'énoncé.

## 6. Template généralisé (Partie E)

**E1 ✅** : seule la source `ubuntu-vm01` est démarrée (`running`) ; `ubuntu-vm02` et `ubuntu-restore01` restent `shut off`.

**E2 ✅** : dans la source, `/usr/bin/cloud-init 26.2-0ubuntu1~24.04.2`, `systemctl is-active ssh qemu-guest-agent` → `active` / `active`.

**E3 ✅** : `sudo cat /etc/netplan/*.yaml` donne :

```yaml
network:
  version: 2
  ethernets:
    enp1s0:
      dhcp4: true
```

DHCP sur l'interface VirtIO `enp1s0`, sans bloc `match:` ni `macaddress:` : aucune dépendance à la MAC source. (Le 1ᵉʳ `cat` sans `sudo` avait donné `Permission denied`, corrigé par `sudo`.)

**E4 ✅** : découverte NoCloud préparée dans la source :

```bash
sudo mkdir -p /etc/cloud/cloud.cfg.d
cat <<'EOF' | sudo tee /etc/cloud/cloud.cfg.d/99-z-tp.cfg
datasource_list: [ NoCloud, None ]
preserve_hostname: false
ssh_deletekeys: true
ssh_genkeytypes: [rsa, ecdsa, ed25519]
EOF
sudo rm -f /etc/cloud/cloud-init.disabled
```

`cloud-init clean --help` confirme la présence de `-s, --seed`. Aucun fichier `cloud-init.disabled` ne subsiste.

**E5 ✅** : `sudo cloud-init clean --logs --seed` puis `sudo poweroff` → `The system will power off now!`, session SSH coupée, `domstate` = `shut off`. La source n'a **pas** été redémarrée ensuite (sinon l'état d'instance aurait été recréé).

**E6 ✅** : copie du disque source vers la référence (jamais la source elle-même) :

```bash
sudo qemu-img convert -p -f qcow2 -O qcow2 \
  /var/lib/libvirt/images/ubuntu-vm01.qcow2 \
  /var/lib/libvirt/images/ubuntu-template-v1.qcow2
```

→ `(100.00/100%)`.

**E7 ✅** : généralisation hors ligne de la **copie** :

```bash
sudo virt-sysprep -a /var/lib/libvirt/images/ubuntu-template-v1.qcow2 \
  --operations machine-id,ssh-hostkeys,udev-persistent-net,logfiles,tmp-files,bash-history
```

Sortie : `[8.2] bash-history`, `[8.2] logfiles`, `[8.4] machine-id`, `[8.4] ssh-hostkeys`, `[8.4] tmp-files`, `[8.4] udev-persistent-net`. Aucune VM n'a été allumée.

*Incident d'environnement (pas un problème de TP)* : le 1ᵉʳ essai a échoué avec `virt-sysprep: error: libguestfs error: /usr/bin/supermin exited with error status 1`. Diagnostic : `ls -l /boot` → `total 0` (WSL2 n'a pas de noyau dans `/boot`). Correction retenue avec l'accord de l'utilisateur : `sudo apt install -y linux-image-generic` → `/boot/vmlinuz-7.0.0-44-generic` + `initrd.img-7.0.0-44-generic` généré par dracut ; ce noyau sert uniquement à l'appliance libguestfs, WSL continue d'utiliser le noyau Microsoft. Relance réussie.

**E8 ✅** : contrôle et versionnage du template :

```
qemu-img check : No errors were found on the image.
                58454/245760 = 23.78% allocated, 0.00% fragmented, 0.00% compressed clusters
qemu-img info  : file format: qcow2, virtual size: 15 GiB, disk size: 3.57 GiB,
                 corrupt: false, aucun backing file (image autonome)
sha256sum      : 8f8e121400482f27b73e73ca716c739d340b809025fcfb4d14311c57bf6b2b6c
```

L'empreinte est enregistrée dans `/home/mohammed/tp1-kvm/preuves/template.sha256`.

Fiche `ubuntu-template-v1.qcow2` :

- OS / architecture / date : Ubuntu **24.04.5 LTS** (Noble Numbat), x86_64, noyau 6.8.0-151-generic ; préparé le 26/11/2026.
- logiciels communs : `cloud-init` 26.2-0ubuntu1~24.04.2, `qemu-guest-agent` 8.2.2, `openssh-server` 9.6p1, `/opt/tp1/version.txt` = `v1` (élément commun conservé).
- firmware et matériel virtuel attendus : **BIOS** (identique à la source, pas d'UEFI), 2048 Mio, 2 vCPU, disque 15 Gio qcow2 sur bus VirtIO, carte réseau VirtIO `enp1s0` en DHCP sur `default` ; ni NVRAM ni TPM à fournir.
- nettoyage effectué (opérations `virt-sysprep`) : `machine-id`, `ssh-hostkeys`, `udev-persistent-net`, `logfiles`, `tmp-files`, `bash-history` ; complété par `cloud-init clean --logs --seed` dans la source avant la copie.
- comptes conservés et restrictions : `root` et `tpuser` conservés pour l'accès console ; **aucun secret personnel ni clé privée utilisateur** dans l'image. Les données propres à l'instance (`srv-source`, machine-id, clés SSH hôte) sont retirées.
- personnalisation au premier démarrage : `99-z-tp.cfg` force `datasource_list: [ NoCloud, None ]`, `preserve_hostname: false`, `ssh_deletekeys: true`, `ssh_genkeytypes: [rsa, ecdsa, ed25519]` → chaque instance recevra son hostname, son machine-id, ses clés SSH et ses paramètres via l'ISO `cidata` (Partie F).
- somme de contrôle : `8f8e121400482f27b73e73ca716c739d340b809025fcfb4d14311c57bf6b2b6c` (fichier `preuves/template.sha256`).
- résultats des tests : `No errors were found`, 23,78 % de clusters alloués, 0 % fragmentés, image autonome sans `backing file`, 3,57 Gio réels pour 15 Gio virtuels.

Explication du nettoyage (machine-id, ssh-hostkeys, udev, logs…) : `machine-id` est l'identifiant unique de la machine : s'il est copié, toutes les instances se déclarent avec le même ID (d'où l'effet observé en Partie D). Les `ssh-hostkeys` sont les clés qui identifient le serveur : les conserver expose les instances à une usurpation d'identité et aux warnings SSH « clé modifiée ». `udev-persistent-net` mémorise l'association entre une MAC et un nom d'interface (`enp1s0`) : si on la garde, la nouvelle VM peut reprendre une règle liée à l'ancienne carte et perdre le réseau. Les `logfiles`, `tmp-files` et `bash-history` peuvent contenir des informations propres à l'instance source (noms, chemins, secrets saisis) : les supprimer évite de reproduire ces données dans chaque déploiement. Ce nettoyage est fait **hors ligne** sur la copie, donc la source reste intacte et le template est réutilisable.

✅ Validation E : **template généralisé conforme** — source nettoyée puis éteinte sans redémarrage, copie indépendante traitée par les 6 opérations `virt-sysprep` demandées, image saine, autonome et versionnée par son empreinte, avec découverte NoCloud prête pour le déploiement des instances (Partie F). La source `ubuntu-vm01` n'a pas été modifiée.

## 7. Déploiement de app01 et app02 (Partie F)

**F1 ✅** : clé utilisateur dédiée créée sur l'hôte : `ssh-keygen -t ed25519 -f "$HOME/.ssh/tp1_kvm" -C "tp1-kvm"` → empreinte `SHA256:AhC7vVdIil1l12EhIHtjrit6zyWr+/QSzwAgfhxTJBU`. La clé privée reste sur l'hôte, seule la publique est injectée.

**F2/F3 ✅ (app01)** : `qemu-img convert` du template vers `ubuntu-app01.qcow2`, puis `virt-sysprep --enable customize` (`Setting a random seed`, `Setting the machine ID`). Métadonnées `instance-id: tp1-ubuntu-app01-v1`, `local-hostname: app01` et `user-data` (hostname, régénération des clés SSH hôte, compte `etudiant` par clé avec sudo NOPASSWD, `/etc/tp-instance`) transportés par l'ISO `ubuntu-app01-seed.iso` (`volid cidata`, 183 extents).

*Incident de copie* : le 1ᵉʳ heredoc a été coupé par une tabulation interprétée comme complétion par bash (`COMPTE_RENDU_TP1.md ...` inséré dans le fichier). Correction : réécriture des métadonnées par une commande `python3` d'une seule ligne, puis régénération de l'ISO. Aucun impact sur la VM.

**F4 ✅** : `virt-install --import` avec disque système + ISO `cidata` en cdrom readonly, réseau `default`, guest-agent, `--noautoconsole` → `Domain creation completed.`

**F5 ✅** : SSH `ssh -i "$HOME/.ssh/tp1_kvm" etudiant@192.168.122.182` puis relevés : `status: done`, `app01`, machine-id `14fffd7847afe424eae77f3e697e01aa`, `Instance : app01 / Reference : ubuntu-template-v1`, `v1`, `enp1s0 192.168.122.182/24`, clé hôte ED25519 `SHA256:vVXFOF142+hDJDUVLNySAVn8hkWTHegr3+yhsCfZ9YM`.

**F6 ✅** : même procédure pour `app02` : `ubuntu-app02.qcow2`, `instance-id: tp1-ubuntu-app02-v1`, `ubuntu-app02-seed.iso`, `ubuntu-app02` créée. SSH `etudiant@192.168.122.87` → `status: done`, `app02`, machine-id `eb7f661463966a20d6aafe6e546ae738`, `Instance : app02`, `v1`, `192.168.122.87/24`, clé hôte ED25519 `SHA256:MjJqHoLYgEcIdY3ztoD8qYTJxryqFcO+grqQMXgb41w`.

**F7 ✅** : vérification croisée.

| Vérification | app01 | app02 | Critère |
|---|---|---|---|
| Nom libvirt / UUID | `ubuntu-app01` / `0ee8b7ae-1c9b-4b95-9e12-34f917d5d3c0` | `ubuntu-app02` / `56e76082-6ef8-4dfd-800d-4dc4ca7725f1` | ✅ différents |
| Disque système | `/var/lib/libvirt/images/ubuntu-app01.qcow2`, 15 Gio / 3,58 Gio | `/var/lib/libvirt/images/ubuntu-app02.qcow2`, 15 Gio / 3,58 Gio | ✅ chemins distincts, aucun `backing file` |
| Adresse MAC | `52:54:00:91:8c:21` | `52:54:00:63:d8:ef` | ✅ différente |
| Hostname | `app01` | `app02` | ✅ personnalisé par cloud-init |
| machine-id | `14fffd7847afe424eae77f3e697e01aa` | `eb7f661463966a20d6aafe6e546ae738` | ✅ différent et non vide |
| Empreinte SSH hôte | `SHA256:vVXFOF142+hDJDUVLNySAVn8hkWTHegr3+yhsCfZ9YM` | `SHA256:MjJqHoLYgEcIdY3ztoD8qYTJxryqFcO+grqQMXgb41w` | ✅ différente |
| instance-id cloud-init | `tp1-ubuntu-app01-v1` | `tp1-ubuntu-app02-v1` | ✅ distinct |
| `/etc/tp-instance` | `Instance : app01 / Reference : ubuntu-template-v1` | `Instance : app02 / Reference : ubuntu-template-v1` | ✅ personnalisé |
| `/opt/tp1/version.txt` | `v1` | `v1` | ✅ même version commune |
| Réseau | `192.168.122.182/24` | `192.168.122.87/24` | ✅ pas de conflit, les deux VM tournent ensemble |

Les `qemu-img info` initiaux ont échoué avec `Failed to get shared "write" lock` car les VM étaient allumées ; ils ont été relus avec `--force-share`, sans rien éteindre.

Template inchangé (`sudo sha256sum -c "$HOME/tp1-kvm/preuves/template.sha256"`) : `/var/lib/libvirt/images/ubuntu-template-v1.qcow2: **OK**` ✅

Réponses aux 5 questions :

1. **Commun aux deux instances** : le système d'exploitation Ubuntu 24.04.5, le noyau, les paquets communs (`cloud-init`, `qemu-guest-agent`, `openssh-server`), le compte utilisateur de base, `/opt/tp1/version.txt = v1`, et le firmware/matériel virtuel (BIOS, 2048 Mio, 2 vCPU, VirtIO). **Doit être unique** : le nom libvirt et l'UUID, le chemin du disque, la MAC, l'adresse IP, le hostname Linux, le `machine-id`, les clés SSH **hôte**, l'`instance-id` cloud-init et le contenu de `/etc/tp-instance`. La clé **utilisateur** peut être commune : c'est une identité d'autorisation, pas d'instance.
2. **Clé publique utilisateur identique** : elle autorise une personne à se connecter ; la mettre dans les deux VM est normal et voulu (même administrateur). Les **clés SSH hôte**, elles, identifient le serveur : si deux serveurs partagent la même clé privée hôte, les clients ne peuvent pas les distinguer et voient un warning « host key changed », ce qui ouvre la porte à une usurpation. L'énoncé demande donc `ssh_deletekeys: true` + `ssh_genkeytypes` dans `user-data`.
3. **Le nom libvirt ne suffit pas** : `--name ubuntu-app01` est une étiquette **du domaine dans libvirt** (gérée par l'hyperviseur, visible dans `virsh list`). Le hostname Linux est une variable du **système invité** (`/etc/hostname`, systemd). Aucun mécanisme ne synchronise les deux automatiquement : c'est cloud-init qui l'écrit via `hostname: app01` + `preserve_hostname: false` au premier démarrage. Sans `user-data`, les deux VM garderaient `srv-source`.
4. **Réutiliser le même `instance-id` sur un disque déjà initialisé** : cloud-init considère que l'instance a déjà été configurée (`status: done`) et **ignore le nouveau `user-data`**. Résultat : hostname, compte `etudiant`, clé autorisée et `/etc/tp-instance` resteraient ceux de la première instance. Il faut un `instance-id` nouveau (ou `cloud-init clean`) pour forcer un nouveau premier démarrage — c'est précisément pour cela que `meta-data` porte `tp1-ubuntu-app01-v1` et `tp1-ubuntu-app02-v1`.
5. **Mieux qu'un clone non généralisé** : ici le template a été nettoyé (`virt-sysprep`, `cloud-init clean`) et chaque copie reçoit une identité **générée au démarrage**, sans intervention manuelle ni risque d'oubli (machine-id, clés hôte, hostname). Un clone non généralisé copie ces identités telles quelles (comme on l'a vu en C5 et D2) et exige de les corriger une par une ; il reproduit aussi les données propres à l'instance source. Le déploiement NoCloud est donc reproductible, automatisable et sûr pour une série de serveurs.

✅ Validation F : **deux VM opérationnelles en parallèle** (`status: done` sur les deux), identités toutes distinctes (UUID, MAC, IP, hostname, machine-id, clés hôte, instance-id, fichier `/etc/tp-instance`), logiciels communs conservés (`v1` sur les deux) et **template inchangé** (`sha256sum -c` = OK). Conforme à l'exercice 10.

## 8. Formats RAW / QCOW2 (Partie G)

**G1 ✅** : création de deux disques **vides** dans `$HOME/tp1-kvm/formats` :

```bash
qemu-img create -f raw disque-raw.img 5G
qemu-img create -f qcow2 disque-qcow2.qcow2 5G
```

```
Formatting 'disque-raw.img', fmt=raw size=5368709120
Formatting 'disque-qcow2.qcow2', fmt=qcow2 cluster_size=65536 extended_l2=off compression_type=zlib size=5368709120 lazy_refcounts=off refcount_bits=16
```

`qemu-img info` relevé :

| | `disque-raw.img` | `disque-qcow2.qcow2` |
|---|---|---|
| `file format` | `raw` | `qcow2` |
| `virtual size` | `5 GiB (5368709120 bytes)` | `5 GiB (5368709120 bytes)` |
| `disk size` | `4 KiB` | `196 KiB` |
| `file length` | `5 GiB` | `192 KiB (197120 bytes)` |
| `cluster_size` | — | `65536` |

**G2 ✅** : taille apparente vs occupation réelle :

```
$ ls -lh disque-*
-rw-r--r-- 1 mohammed mohammed 193K ... disque-qcow2.qcow2
-rw-r--r-- 1 mohammed mohammed 5.0G ... disque-raw.img

$ du -h disque-*
196K    disque-qcow2.qcow2
4.0K    disque-raw.img
```

**G3 ✅** : conversion et comparaison :

```bash
qemu-img convert -p -f raw -O qcow2 disque-raw.img disque-converti.qcow2
qemu-img info disque-converti.qcow2
qemu-img compare -f raw -F qcow2 disque-raw.img disque-converti.qcow2
```

```
(100.00/100%)
file format: qcow2
virtual size: 5 GiB (5368709120 bytes)
disk size: 196 KiB
cluster_size: 65536
Images are identical.
```

La 1ʳᵉ tentative de `compare` portait un `~` en fin de nom (`disque-converti.qcow2~`) et a donné `No such file or directory` ; la commande corrigée a confirmé l'égalité. Le contenu logique est identique malgré les formats et les tailles de fichiers différents.

| Notion | Explication avec les valeurs observées |
|---|---|
| Taille virtuelle | Capacité présentée à la VM : **5 GiB** pour les deux disques (`qemu-img info`). C'est cette valeur que voit le système invité, pas la taille du fichier sur l'hôte. |
| Taille apparente (`ls -lh`) | Longueur logique du fichier : **5.0G** pour le RAW, **193K** pour le QCOW2. `ls` ne dit rien des blocs réellement écrits. |
| Occupation réelle (`du`) | Blocs effectivement alloués : **4.0K** pour le RAW, **196K** pour le QCOW2. Le RAW est un *sparse file* : 5 Gio d'adressage, 4 Kio de données. |
| Thin provisioning | Allocation progressive : on ne consomme de l'espace qu'au fur et à mesure des écritures. Ici les deux disques sont vides, donc quasi vides sur l'hôte ; il faut quand même surveiller l'espace libre, car une VM qui écrit peut remplir le stockage. |
| RAW | Format simple, sans métadonnées : une image bit à bit du disque. Peut être *sparse* selon le système de fichiers (ici `du` = 4.0K). Pas de snapshots internes ni de backing file natif. |
| QCOW2 | Format avec métadonnées (d'où ~196 KiB même vide), allocation dynamique par clusters de **65536** octets, et fonctionnalités avancées : backing files, snapshots internes, compression (`zlib`), `lazy_refcounts: false`. |

Réponses aux 6 questions :

1. **RAW de 5 Gio occupant moins** : `qemu-img create -f raw … 5G` crée un **fichier sparse**. Le système de fichiers enregistre une taille logique de 5 Gio (`ls -lh` → `5.0G`, `file length` → 5 GiB) mais n'alloue pas les blocs non écrits : `du -h` → `4.0K` et `qemu-img info` → `disk size: 4 KiB`. Les zéros sont « implicites ».
2. **« RAW occupe toujours toute sa capacité » est faux** : c'est vrai seulement si le fichier est créé **préalloué** (`qemu-img create -f raw -o preallocation=full …`) ou entièrement rempli d'écritures. La préallocation dépend du FS et des options de création ; ici la mesure réelle (`du` = 4.0K) contredit l'affirmation. D'où l'énoncé : ne pas inventer de tailles, relever les sorties.
3. **QCOW2 ≠ OS installé** : le format ne décrit que le **contenant** (métadonnées, clusters, backing files, snapshots). Le disque créé en G1 est un QCOW2 valide de 5 Gio avec `corrupt: false`, mais il n'a ni partition, ni noyau, ni GRUB : il ne peut pas démarrer. Le QCOW2 de la Partie D, lui, contenait Ubuntu 24.04.5 parce qu'on y avait **installé** le système auparavant.
4. **Convertir ne généralise pas** : `qemu-img convert` copie le **contenu logique** vers un autre format. Il ne touche ni au hostname, ni au `machine-id`, ni aux clés SSH hôte, ni aux logs. La preuve est en D : la capture convertie gardait `srv-source` et l'empreinte `ErgGvS6a…`. La généralisation demande `cloud-init clean` / `virt-sysprep` (Parties E et F).
5. **Oui, un template peut être en RAW** : rien dans cloud-init ou libvirt n'impose QCOW2. Le RAW est même simple et rapide. Mais on perd les snapshots internes, la compression et les backing files, et l'occupation peut devenir importante si le fichier est préalloué. Ici le template est en QCOW2 car on veut de l'allocation dynamique et un fichier autonome vérifiable par `sha256sum`.
6. **Conversion hors ligne dans ce TP** : on copie/convertit des disques **éteints** pour garantir une image cohérente (pas d'écritures en cours, pas de cache sale) et éviter le verrou `Failed to get shared "write" lock` observé en F7 quand les VM tournaient. Règle de sécurité n°1 du plan : ne jamais copier ou convertir un disque pendant que la VM tourne.

✅ Validation G : **sorties réelles commentées sans tailles inventées** — deux disques vides de 5 GiB créés, écart mesuré entre `ls -lh` (5.0G vs 193K) et `du -h` (4.0K vs 196K), conversion RAW → QCOW2 à 100 % et `qemu-img compare` → `Images are identical.` Les notions (virtuel / apparent / réel / thin provisioning / RAW / QCOW2) et les 6 questions sont traitées. Conforme à l'exercice 11.

## 9. Études de cas (Partie H)

**1. Tester une mise à jour risquée sur une copie d’un serveur existant.**
- **Choix principal :** **clone complet** de la VM, dans un environnement isolé (réseau séparé ou `default` sans accès production). Un snapshot peut compléter un test très local, mais il ne donne pas la même indépendance.
- **Justification :** on reproduit l’état exact de la machine tout en gardant l’original intact ; le clone a son propre disque (preuve en C6 avec `clone.txt`).
- **Risque :** si le clone n’est pas généralisé, il garde le hostname, le `machine-id` et les clés SSH hôte du serveur : collision d’identité s’il est branché sur le même réseau.
- **Vérification :** `virsh domstate`, UUID/MAC distincts, disque sans `backing file`, puis test de l’indépendance (`touch` d’un fichier témoin dans le clone seulement).

**2. Fournir vingt VM Linux identiques en logiciels, avec noms et identités distincts.**
- **Choix principal :** **template généralisé** + personnalisation par instance (comme `app01`/`app02` en F).
- **Justification :** une seule référence logicielle (`v1` sur les deux) et une identité générée au premier démarrage par cloud-init/NoCloud ; c’est reproductible et automatisable.
- **Risque :** réutiliser le même `instance-id` ou une seed obsolète → cloud-init considère l’instance déjà configurée et ignore le `user-data` (hostname et comptes inchangés).
- **Vérification :** `cloud-init status --wait` = `done`, hostnames `appXX`, `machine-id` et clés SSH hôte tous distincts, `/etc/tp-instance` personnalisé, et `sha256sum -c` du template = OK.

**3. Conserver le système installé d’une VM avant une migration.**
- **Choix principal :** **image d’OS cohérente** (capture du disque à l’arrêt) + sauvegarde de la configuration de la VM (XML libvirt) et de ses dépendances.
- **Justification :** le disque seul ne suffit pas : firmware, ordre de démarrage, contrôleur VirtIO, réseau et éventuel TPM/NVRAM sont hors du disque (cf. Résultat attendu de l’exercice 7 et question 3 de l’exercice 8).
- **Risque :** copier un disque pendant que la VM écrit → image incohérente ; ou oublier un élément de configuration → VM non amorçable après réimportation.
- **Vérification :** `domstate` = `shut off`, `qemu-img check` = `No errors were found`, pas de `backing file`, et **test de restauration obligatoire** (`virt-install --import` puis `cat /opt/tp1/version.txt` = `v1`, comme en D2).

**4. Disposer d’un fichier QCOW2 vide et obtenir un serveur Ubuntu opérationnel.**
- **Choix principal :** **installer depuis une ISO** (autoinstall NoCloud dans notre parcours) ou partir d’une **image d’OS compatible** déjà installée.
- **Justification :** un QCOW2 vide n’a ni partition, ni noyau, ni GRUB : le format n’est que le contenant (preuve en G1 : `corrupt: false` mais non amorçable).
- **Risque :** croire que `qemu-img create -f qcow2` suffit ; ou utiliser une image incompatible avec le firmware/contrôleur choisi.
- **Vérification :** `qemu-img info`, puis au premier boot `/etc/os-release` = Ubuntu 24.04.5 et SSH actif ; dans notre cas l’autoinstall a affirmé l’installation.

**5. Transmettre une base Linux préinstallée et réutilisable à plusieurs équipes.**
- **Choix principal :** **template généralisé documenté**, audité et versionné (`ubuntu-template-v1.qcow2` + empreinte).
- **Justification :** chaque équipe part du même socle sain, sans identité résiduelle ni secret personnel, et peut ajouter sa propre personnalisation.
- **Risque :** laisser un `machine-id`, des clés SSH hôte, des logs ou une clé privée utilisateur dans l’image ; ou modifier la référence après sa signature.
- **Vérification :** `virt-sysprep` (6 opérations), `cloud-init clean --logs --seed`, `qemu-img check`, et `sha256sum -c preuves/template.sha256` = **OK** après les déploiements.

**6. Restaurer une application utilisant trois disques et une base de données.**
- **Choix principal :** **sauvegarde cohérente de l’ensemble** : les trois disques + les données applicatives + la configuration (XML, ordre des disques, contrôleurs), idéalement avec arrêt propre ou snapshot cohérent côté application.
- **Justification :** une simple copie du disque système ne suffit pas : la base peut être sur un autre disque et être en cours d’écriture. L’énoncé de l’exercice 8 prévient qu’il faut déclarer chaque disque avec son `--disk` et conserver le firmware.
- **Risque :** restauration incohérente (base corrompue), disques attachés dans le mauvais ordre, ou même disque attaché à deux VM (`Failed to get shared "write" lock` en F7).
- **Vérification :** `domstate` = `shut off` avant copie, `qemu-img check` sur chaque disque,UUID/MAC distincts, et test applicatif après redémarrage (intégrité de la base).

**7. Créer rapidement cinq VM temporaires en minimisant le stockage local.**
- **Choix principal :** éventuellement des **clones liés** à une référence **immuable** (`qemu-img create -f qcow2 -F qcow2 -b "$TEMPLATE" overlay.qcow2`), sinon des clones complets si l’isolement prime.
- **Justification :** l’overlay ne stocke que les différences : gain de place et démarrage rapide ; l’aplatissement hors ligne (`qemu-img convert`) permet ensuite de produire une image autonome.
- **Risque :** **dépendance à la chaîne de backing files** : la base ne doit plus être modifiée ni supprimée, et déplacer seulement l’overlay ne déplace pas toute la VM. Croître jusqu’à remplir le stockage si les écritures sont nombreuses.
- **Vérification :** `qemu-img info --backing-chain overlay.qcow2` pour voir la base, puis personnalisation analogue à F (jamais démarrer l’overlay sans seed). *Approfondissement facultatif du PDF : non exécuté ici ; le parcours principal demandait des clones complets (Partie C).*

**8. Nouvelle MAC mais hostname et clé SSH hôte identiques après clonage : le clonage a-t-il échoué ?**
- **Choix principal :** **non, pas nécessairement** : le clonage a bien fonctionné.
- **Justification :** libvirt régénère les identités **matérielles** (UUID, MAC, chemin du disque), mais les identités **internes de l’OS** (hostname, `machine-id`, clés SSH hôte) sont copiées telles quelles. C’est exactement ce qu’on a observé en C5 : `ubuntu-vm02` avait une nouvelle MAC `52:54:00:fa:cd:c9` mais le hostname `srv-source` et l’empreinte ED25519 `ErgGvS6a…`. Les deux mécanismes ne sont pas les mêmes.
- **Risque :** utiliser le clone comme serveur de production : les clients SSH voient la même clé d’hôte, les outils ne distinguent pas les machines, et cloud-init ne peut pas personnaliser un état déjà initialisé.
- **Vérification :** `virsh domuuid`/`domifaddr` (différents), puis dans la VM `hostnamectl --static`, `cat /etc/machine-id`, `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` (identiques) → conclure à un clonage réussi mais **non généralisé** ; corriger avec `virt-sysprep` + NoCloud (Parties E/F).

✅ Validation H : **8 cas traités avec les 4 volets demandés** (choix principal, justification, risque, vérification) et appuis concrets sur les preuves du TP (C5, D2, F5/F6, G1/G3). La synthèse personnelle est donnée en §11.

## 10. Difficultés rencontrées

**Symptôme 1 — installation graphique bloquée.** L’installateur Ubuntu affichait « Désolé, un problème est survenu lors de l’installation » ; après fermeture du rapport, le disque contenait bien les fichiers mais le boot restait sur `Booting from Hard Disk...`. **Diagnostic** : `curthooks` s’était arrêté pendant l’installation du noyau et de `grub-pc` ; le disque n’avait ni noyau dans `/boot`, ni GRUB amorçable, ni `fstab`. **Solution** : reprise propre en autoinstall (`autoinstall ds=nocloud` via ISO `cidata`), puis réparation hors ligne du disque.

**Symptôme 2 — invite `grub>` au lieu du menu.** GRUB était installé mais `update-grub` n’avait trouvé aucun noyau : `/boot` ne contenait que le dossier `grub`. **Solution** : installer `linux-image-generic` dans le système monté via `qemu-nbd`, puis régénérer la configuration.

**Symptôme 3 — `Kernel panic : VFS: Unable to mount root fs on unknown-block(0,0)`.** Deux causes : la ligne de boot utilisait `root=/dev/nbd0p2` (périphérique qui n’existe que pendant la réparation) et aucun `initrd.img-...` n’avait été créé. Le script `/usr/sbin/update-initramfs` avait été remplacé par `#!/bin/true` par `curtin`. **Solution** : créer `/etc/fstab` avec le vrai UUID, forcer `GRUB_DEVICE=UUID=...`, ajouter les modules `virtio` dans `/etc/initramfs-tools/modules`, puis lancer directement `/usr/sbin/mkinitramfs -o /boot/initrd.img-6.8.0-151-generic 6.8.0-151-generic` et `update-grub`.

**Symptôme 4 — VM qui s’éteint au démarrage / réseau `default` inactif.** À certains redémarrages du sous-système WSL, libvirt laissait une unité systemd `machine-qemu-...scope` bloquée et le réseau `default` s’arrêtait. **Solution** : `systemctl reset-failed` puis `virsh net-start default`, puis redémarrage de la VM. La VM est désormais stable et `running`.

## 11. Conclusion personnelle

« **Je choisis un clone** quand je veux reproduire rapidement **l’état exact d’une machine existante** pour un test, une expérimentation ou un retour arrière : le disque est copié tel quel, et je vérifie que l’original reste intact. C’est ce qu’on a fait en C pour `ubuntu-vm02`, avec la preuve `clone.txt`. Mais je me souviens qu’un clone non généralisé copie aussi l’identité interne (hostname `srv-source`, machine-id, clés SSH hôte), donc je ne l’utilise pas tel quel en production.

**Je choisis un template** quand je dois déployer **plusieurs instances qui partagent les mêmes logiciels mais pas la même identité**. Je prépare une référence unique, je la nettoie (`cloud-init clean`, `virt-sysprep`), je la signe par son `sha256sum`, puis chaque VM reçoit son hostname, son machine-id et ses clés via NoCloud au premier démarrage. C’est le parcours des Parties E et F avec `app01` et `app02` : même `v1`, identités toutes distinctes, template inchangé (`OK`). C’est le bon réflexe pour une série de serveurs.

**Je choisis une image** quand l’objectif est de **conserver ou transmettre le système dans un état donné**, indépendamment de la machine qui l’a produit : avant une migration, pour archiver, ou pour réimporter plus tard sans réinstaller. Dans ce cas je l’arrête, je la capture avec un nouveau nom, je contrôle `qemu-img check` et je documente une empreinte — comme `ubuntu-os-capture-v1.qcow2` en D — puis je teste systématiquement une restauration (`--import`) avant de considérer l’image fiable. »

En résumé : **clone = même état, template = même socle + identités propres, image = même système dans le temps.** Le point commun, c’est de ne jamais travailler sur l’original et de toujours vérifier par une preuve observée.

## 12. Annexe — captures d’écran

Les captures ci-dessous sont conservées dans `TP1-KVM/preuves-images/`. Elles illustrent les étapes et les difficultés décrites dans les sections 2, 3 et 10.

**Capture 1 — choix du stockage (§3).** Écran d’installation : disque entier `/dev/vda` de 15 Gio, groupe LVM proposé, case LUKS non cochée (conforme au TP : pas de chiffrement).

![Stockage LVM / LUKS](preuves-images/01-stockage-lvm-luks.png)

**Capture 2 — résumé du système de fichiers (§3).** Partition `ext4` de 15 Gio sur `/dev/vda`, partition BIOS `grub` de 1 Mio : firmware BIOS conservé, pas d’UEFI.

![Résumé du disque vda](preuves-images/02-resume-disque-vda.png)

**Capture 3 — création du compte (§3).** Saisie du nom d’utilisateur et du mot de passe ; le compte `tpuser` servira aux connexions SSH des parties suivantes.

![Compte utilisateur](preuves-images/03-compte-tpuser.png)

**Capture 4 — Ubuntu Pro ignoré (§3).** Choix « Skip for now » : aucun abonnement n’est activé, conformément à une installation minimale.

![Ubuntu Pro ignoré](preuves-images/04-ubuntu-pro-skip.png)

**Capture 5 — serveur OpenSSH (§3).** Sélection de « Installer le serveur OpenSSH » avec authentification par mot de passe : prérequis aux vérifications SSH (B5, D2, F).

![Installation OpenSSH](preuves-images/05-openssh-active.png)

**Capture 6 — paquets snaps proposés (§3).** Liste des snaps serveur ; aucun n’est indispensable au TP.

![Snaps proposés](preuves-images/06-snaps.png)

**Capture 7 — étapes de l’autoinstall (§10, difficulté 1).** Journal `subiquity/.../apply_autoinstall_config` puis `curtin command in-target installing system` : l’installation automatique démarre, mais s’arrêtera plus tard sur `curthooks`.

![Autoinstall curtin](preuves-images/07-autoinstall-curtin.png)

**Capture 8 — rapport de crash Subiquity (§10, difficulté 1).** `ProblemType: Bug`, `CrashDB: subiquity`, dmesg kernel `6.8.0-139-generic` : diagnostic de l’échec de l’installateur graphique.

![Crash Subiquity](preuves-images/08-crash-subiquity.png)

**Capture 9 — fin de l’autoinstall (§10, difficulté 1).** Nouvelle passe `subiquity/Debconf/...` puis `curtin command install partitioning step` avant la reprise propre qui a abouti.

![Autoinstall appliqué](preuves-images/09-autoinstall-applique.png)

**Capture 10 — diagnostic depuis l’hôte WSL (§2 et §3).** Terminal WSL dans le dossier du TP avec une commande `virsh -c qemu:///system ...` : pilotage de libvirt depuis l’hôte, jamais depuis l’invité.

![Terminal virsh](preuves-images/10-virsh-terminal.png)

---

Grille : /20 — installation et diagnostic (2), VM (4), clone (3), image (3), template + instances (5), formats et choix (2), qualité du compte rendu (1).
