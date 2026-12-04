# TP1 — KVM / QEMU / libvirt

Travail réalisé sur **Ubuntu 24.04.5 LTS** (hôte WSL2 Ubuntu, VM invitées Ubuntu 24.04.5).

## Structure du dossier

```
tp1-kvm/
├── iso/          # ISO d'installation et seeds NoCloud (app01 / app02)
├── images/       # références des disques QCOW2 créés (vm01, vm02, restore01, app01, app02)
├── templates/    # référence du template généralisé ubuntu-template-v1.qcow2
├── scripts/      # scripts bash des étapes B → F
└── README.md     # ce fichier
```

Les **vrais fichiers `.iso` et `.qcow2`** (plusieurs Go) restent sur l'hôte WSL dans
`/var/lib/libvirt/boot/` et `/var/lib/libvirt/images/`. Ils ne sont pas poussés sur GitHub
(limite de taille), mais leurs noms et rôles sont documentés dans `images/` et `templates/`.
Les **seeds NoCloud réels** utilisés pour `app01` et `app02` sont bien présents dans `iso/`
(`seed-app01.iso`, `seed-app01-user-data`, `seed-app01-meta-data`, etc.).

## Étapes couvertes

| Étape | Script | Résultat |
|---|---|---|
| B — installation | `scripts/01-install-vm.sh` | `ubuntu-vm01` (2048 Mio, 2 vCPU, 15 Go qcow2, VirtIO) |
| C — clone | `scripts/02-clone-vm.sh` | `ubuntu-vm02`, indépendance prouvée |
| D — image + restauration | `scripts/03-capture-restore.sh` | `ubuntu-os-capture-v1`, `ubuntu-restore01` |
| E — template | `scripts/04-create-template.sh` | `ubuntu-template-v1`, `virt-sysprep` (6 opérations) |
| F — instances | `scripts/05-deploy-apps.sh` | `ubuntu-app01` / `ubuntu-app02`, identités distinctes |

## Remarque

Toutes les VM sont arrêtées (`shut off`). Le template reste inchangé.
