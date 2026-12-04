# TP2 · Cloud-Init

Master BD2C · FSAC · Module Virtualisation et Cloud Computing · 2026/2027
Étudiant : **Mohammed** (`simomn23`)

Personnalisation et automatisation de VM Ubuntu 24.04 avec **Cloud-Init / NoCloud**,
sur l'hyperviseur KVM/libvirt du TP1.

## Structure

| Chemin | Rôle | Équivalent sujet |
|---|---|---|
| `cloud-init/` | `user-data`, `meta-data`, `network-config` (exemples statiques) | `nocloud/` |
| `profiles/` | profils de service `web.yml`, `db.yml`, `admin.yml` | `profiles/` |
| `templates/` | template Jinja2 `user-data.j2` | `templates/` |
| `inventory/` | inventaire `vms.yml` (3 VM) | `inventory/` |
| `scripts/` | `setup.sh`, `build-seed.sh`, `deploy.sh`, `check.sh`, `verify-vm.sh`, `cleanup.sh` | — |
| `output/` | configurations générées par VM (`user-data`, `meta-data`, `network-config`) | `generated/` |
| `images/` | références de l'image de base et des seeds | `images/` |
| `generate.py` | génération Jinja2 → `output/` | `generate.py` |
| `docs/RAPPORT.md` | compte rendu complet | — |

## Prérequis

- KVM/libvirt opérationnels (TP1), réseau `default` actif.
- Image de base généralisée : `/var/lib/libvirt/images/ubuntu-template-v1.qcow2`.
- Outils : `genisoimage`, `virt-install`, `qemu-img`, `python3`, `python3-venv`.

## Démarrage rapide

```bash
# 1. Outils + environnement Python + clé SSH
bash scripts/setup.sh

# 2. Générer les configurations des 3 VM
bash scripts/generate.sh
find output -type f | sort

# 3. Construire une ISO NoCloud par VM
bash scripts/build-seed.sh

# 4. Déployer les VM (1024 Mo / VM pour tenir sur 8 Go)
bash scripts/deploy.sh

# 5. Vérifier
bash scripts/check.sh

# 6. Vérifier une VM par SSH (hostname, cloud-init, réseau, rôle, services)
bash scripts/verify-vm.sh <IP>
```

Connexion SSH :

```bash
ssh -i ~/.ssh/bd2c_tp2 etudiant@<IP>
hostnamectl
cloud-init status --long
```

## Règles respectées

- **Aucune clé privée** dans le dépôt : seule la clé publique est utilisée.
- **`instance-id` unique** par VM (`iid-bd2c-web`, `iid-bd2c-db`, `iid-bd2c-admin`).
- **Disques indépendants** : copie de l'image de base, aucun `backing file`.
- **Image source jamais modifiée** pendant qu'une VM l'utilise.
- **Paquets adaptés à Ubuntu** (`sudo`, pas `wheel`).
- **Commandes reproductibles** dans `scripts/`.
- Les gros fichiers (`.qcow2`, `.iso`) ne sont pas versionnés (voir `.gitignore`).

## Livrables

1. Arborescence du projet
2. `user-data`, `meta-data`, `network-config`
3. Trois profils YAML
4. Template Jinja2 + `generate.py`
5. Inventaire des VM
6. Scripts de création et de vérification
7. Captures dans `docs/images/`
8. Compte rendu : [`docs/RAPPORT.md`](docs/RAPPORT.md)
