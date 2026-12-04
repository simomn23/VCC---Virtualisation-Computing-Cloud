# TP1 · KVM / QEMU / libvirt

Master BD2C · FSAC · Module Virtualisation et Cloud Computing · 2026/2027
Étudiant : **Mohammed** (`simomn23`)

Hôte : Windows 11 + WSL2 Ubuntu 26.04 (virtualisation imbriquée). VM invitées : Ubuntu Server 24.04.5,
2 vCPU, 2 Gio, QCOW2 15 Gio, VirtIO, NAT `default`.

## Contenu

| Chemin | Rôle |
|---|---|
| `scripts/install_kvm.sh` | Vérifie VT-x et installe KVM/libvirt (Ex. 1-2) |
| `scripts/create_vm.sh` | Vérifie l'ISO et crée la VM source `ubuntu-vm01` (Ex. 3-4) |
| `scripts/inside_vm.sh` | À lancer dans la VM : `setup` (Ex. 5) et `template` (Ex. 9) |
| `scripts/clone_vm.sh` | `clone` (Ex. 6), `capture` (Ex. 7), `restore` (Ex. 8) |
| `scripts/template_vm.sh` | `build` (template) et `deploy` (`ubuntu-app01` / `ubuntu-app02`) (Ex. 9-10) |
| `scripts/package_images.sh` | Compresse et découpe les images pour publication |
| `images/` | SHA256 et notice de reconstruction des images (voir `images/README.md`) |
| `docs/RAPPORT.md` | Rapport complet : captures et réponses aux questions |
| `docs/images/` | Captures d'installation et preuves |

## Ordre d'exécution

Sur l'hôte :
```bash
git clone <url-du-repo> && cd <repo>
bash scripts/install_kvm.sh          # puis se reconnecter
bash scripts/create_vm.sh            # ou --text pour installer en console
```
Installer Ubuntu (hostname `srv-source`, OpenSSH coché), puis, **dans la VM** :
```bash
bash inside_vm.sh setup              # copier scripts/inside_vm.sh dans la VM
```
De nouveau sur l'hôte :
```bash
bash scripts/clone_vm.sh clone       # clone complet, comparer les identités
bash scripts/clone_vm.sh capture     # image n°1 : capture non généralisée
bash scripts/clone_vm.sh restore     # réimport et test
```
Dans la VM source (seule allumée) :
```bash
bash inside_vm.sh template           # prépare cloud-init puis éteint
```
Sur l'hôte :
```bash
bash scripts/template_vm.sh build    # image n°2 : template généralisé
bash scripts/template_vm.sh deploy   # app01 / app02 avec seeds NoCloud
```

Chaque script refuse d'écraser un fichier existant et attend l'arrêt effectif
des VM avant de copier un disque.

## Images produites

| Image | Généralisée | SHA256 |
|---|---|---|
| `ubuntu-os-capture-v1.qcow2` | non | `5f0b7e41…7ef5` |
| `ubuntu-template-v1.qcow2` | oui (`virt-sysprep`) | `8f8e1214…2b6c` |

ISO utilisée : `ubuntu-24.04.5-live-server-amd64.iso`
(SHA256 `97f3d7ff…0fd8`, vérifiée `OK`).

## Résultats clés

- **Clone** : UUID et MAC différents ; machine-id, clés SSH hôte et IP identiques
  (identités dupliquées) ; disques indépendants (aucun `backing file`).
- **Capture** : démarre avec `--import` et retrouve le fichier témoin `/opt/tp1/version.txt`.
- **Template** : machine-id et clés SSH hôte supprimés, régénérés au premier démarrage.
- **Déploiement** : `app01` et `app02` tournent en parallèle avec des identités
  distinctes (UUID, MAC, IP, hostname, machine-id, clés SSH, `instance-id`) ; le
  template reste inchangé (`sha256sum -c` = OK).

## Remarque sur les fichiers volumineux

Les vrais fichiers `.iso` et `.qcow2` (plusieurs Gio) restent sur l'hôte dans
`/var/lib/libvirt/boot/` et `/var/lib/libvirt/images/`. Ils ne sont pas poussés
sur GitHub à cause de la limite de taille ; leur nom, leur rôle et leur SHA256
sont documentés ici et dans `images/README.md`.

Rapport détaillé avec captures : [`docs/RAPPORT.md`](docs/RAPPORT.md).
