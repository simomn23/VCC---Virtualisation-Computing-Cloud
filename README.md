# TP2 · Cloud-Init

Master BD2C · FSAC · Module Virtualisation et Cloud Computing · 2026/2027
Étudiant : **Mohammed** (`simomn23`)

Hôte : Windows 11 + WSL2 Ubuntu 26.04 (7,6 Go de RAM). Invitées : Ubuntu Server 24.04.5,
2 vCPU, 1 Gio, QCOW2 15 Gio, VirtIO, NAT `default`.
Image de base : `ubuntu-template-v1.qcow2` (template généralisé du TP1).

## Contenu

| Chemin | Rôle |
|---|---|
| `cloud-init/user-data` | cloud-config : hostname, utilisateur, clé SSH, paquets, fichiers, `runcmd` (Ex. 2, 5, 7) |
| `cloud-init/meta-data` | `instance-id` et `local-hostname` (Ex. 3) |
| `cloud-init/network-config` | réseau v2 DHCP ; exemple statique dans `network-config-static` (Ex. 6) |
| `profiles/` | profils `web.yml`, `db.yml`, `admin.yml` (Ex. 8) |
| `templates/user-data.j2` | template Jinja2 (Ex. 9) |
| `inventory/vms.yml` | inventaire des 3 VM (Ex. 10) |
| `generate.py` / `scripts/generate.sh` | génération des configurations (Ex. 10) |
| `scripts/build-seed.sh` | ISO NoCloud `cidata` par VM (Ex. 3, 10) |
| `scripts/deploy.sh` | copies indépendantes + `virt-install --import` (Ex. 4, 10) |
| `scripts/check.sh` / `scripts/verify-vm.sh` | vérifications réseau et SSH (Ex. 10-12) |
| `scripts/cleanup.sh` | suppression des VM de test |
| `output/` | configurations générées par VM |
| `images/README.md` | image de base et SHA256 |
| `docs/RAPPORT.md` | rapport complet : réponses et captures |
| `docs/images/` | captures de preuve |

## Ordre d'exécution

```bash
git clone <url-du-repo> && cd <repo>
bash scripts/setup.sh          # outils + clé SSH
bash scripts/generate.sh       # output/<vm>/user-data + meta-data
bash scripts/build-seed.sh     # output/<vm>/seed.iso
bash scripts/deploy.sh         # 3 VM (1 Gio / VM)
bash scripts/check.sh          # état + IP
bash scripts/verify-vm.sh <IP> # SSH, cloud-init, réseau, rôle, services
```

Connexion SSH :

```bash
ssh -i ~/.ssh/bd2c_tp2 etudiant@<IP>
```

## VM déployées

| VM | Hostname | Rôle | IP |
|---|---|---|---|
| `bd2c-web` | `web01` | web (Nginx) | `192.168.122.198` |
| `bd2c-db` | `db01` | db (PostgreSQL) | `192.168.122.88` |
| `bd2c-admin` | `admin01` | admin (htop, tree, vim) | `192.168.122.206` |

## Résultats clés

- **Cloud-Init** : `status: done`, datasource `NoCloud` (`seed=/dev/sr0`), `errors: []`.
- **NoCloud** : une ISO `cidata` par VM, `instance-id` uniques (`iid-bd2c-*`).
- **SSH** : utilisateur `etudiant`, groupe `sudo`, connexion par clé uniquement
  (`ssh_pwauth: false`).
- **Réseau** : `enp1s0` en DHCP `192.168.122.198/24`, passerelle `192.168.122.1`.
- **Services** : Nginx actif sur `web01`, PostgreSQL 16.15 actif sur `db01`, outils
  d'administration sur `admin01`.
- **Disques** : 3 copies indépendantes du template, aucun `backing file`.
- **Template** : inchangé après déploiement.

## Remarque sur les fichiers volumineux

Les `.qcow2` et `.iso` (plusieurs Gio) restent sur l'hôte dans
`/var/lib/libvirt/images/` et ne sont pas poussés sur GitHub.
Leur rôle et le SHA256 de l'image de base sont documentés dans
[`images/README.md`](images/README.md).

## Livrables

1. Arborescence du projet
2. `user-data`, `meta-data`, `network-config`
3. Trois profils YAML
4. Template Jinja2 + `generate.py`
5. Inventaire des VM
6. Scripts de création et de vérification
7. Captures dans `docs/images/`
8. Compte rendu : [`docs/RAPPORT.md`](docs/RAPPORT.md)
