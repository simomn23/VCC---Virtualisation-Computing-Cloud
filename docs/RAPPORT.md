# Compte rendu — TP n° 2 : Cloud-Init

Nom : **Mohammed** — Master BD2C · FSAC · 2026/2027

Hôte : Windows 11 + WSL2 Ubuntu 26.04 (7,6 Go de RAM). Invitées : Ubuntu Server 24.04.5.
Hyperviseur : KVM/libvirt (TP1). Image de base : `ubuntu-template-v1.qcow2`.

> Résultats réels collectés le 4 décembre 2026 sur les VM `bd2c-web` (web01),
> `bd2c-db` (db01) et `bd2c-admin` (admin01).

---

## Partie I — Initiation et configuration des VM

### Exercice 1 — Découverte de Cloud-Init

Commandes exécutées dans la VM :

```bash
cloud-init --version
cloud-init status --long
cloud-init query ds 2>/dev/null || true
systemctl list-units "cloud-init*" --all
```

**Résultat observé sur `web01` :**

```text
/usr/bin/cloud-init 26.2-0ubuntu1~24.04.2
status: done
extended_status: done
detail: DataSourceNoCloud [seed=/dev/sr0]
errors: []
```

Services observés : `cloud-init-local.service`, `cloud-init.service`,
`cloud-init-hotplugd.service`, `cloud-init-hotplugd.socket`, `cloud-init.target`.

> Le warning `90-installer-network.cfg, insufficient permissions` est bénin :
> il vient de la configuration réseau de l'installateur Ubuntu et ne bloque pas
> cloud-init (`errors: []`).

**Rôle d'une datasource :** c'est la source qui fournit à cloud-init les données de
configuration (`user-data`, `meta-data`, `network-config`). Ici la datasource est
**NoCloud**, qui lit une ISO de volume `cidata`.

**Premier démarrage vs gestion continue :** au premier démarrage, cloud-init applique
la configuration (utilisateurs, réseau, paquets…) puis marque l'instance comme
« done ». Aux démarrages suivants, il ne rejoue pas la même configuration sauf si
l'`instance-id` change ou si l'on force `cloud-init clean`.

### Exercice 2 — Premier fichier `user-data`

Fichier : `cloud-init/user-data`.

| Champ | Rôle |
|---|---|
| `hostname` | nom d'hôte de la VM |
| `users` | comptes créés au premier démarrage |
| `groups` | groupes de l'utilisateur (`sudo` sur Ubuntu) |
| `lock_passwd` | verrouille le mot de passe (connexion par clé uniquement) |

Validation YAML :

```bash
python3 -c "import yaml; yaml.safe_load(open('cloud-init/user-data')); print('YAML OK')"
```

**Résultat :** `YAML OK`. Le fichier contient aussi les blocs des exercices 5 et 7
(clé SSH, `ssh_pwauth`, `packages`, `write_files`, `runcmd`), fusionnés dans un seul
document YAML sans clés dupliquées.

### Exercice 3 — Datasource NoCloud et ISO seed

```bash
genisoimage -output seed-vm01.iso -volid cidata -joliet -rock cloud-init/user-data cloud-init/meta-data
ls -lh seed-vm01.iso
```

**Résultat :** `seed-vm01.iso` créée, taille **366 Ko**, label `cidata`.

**Pourquoi `instance-id` doit changer :** cloud-init l'utilise pour savoir si
l'instance a déjà été configurée. Un nouvel `instance-id` force un nouveau premier
démarrage et l'application du nouveau `user-data`.

**Rôle du volume `cidata` :** c'est le marqueur que la datasource NoCloud cherche
pour trouver `user-data`, `meta-data` et éventuellement `network-config`.

### Exercice 4 — Déployer une VM KVM personnalisée

```bash
sudo cp /var/lib/libvirt/images/ubuntu-template-v1.qcow2 /var/lib/libvirt/images/bd2c-vm01.qcow2
sudo virt-install --connect qemu:///system \
  --name bd2c-vm01 --memory 1024 --vcpus 2 \
  --disk path=/var/lib/libvirt/images/bd2c-vm01.qcow2,format=qcow2,bus=virtio \
  --disk path=/var/lib/libvirt/images/bd2c-vm01-seed.iso,device=cdrom \
  --network network=default,model=virtio --import \
  --os-variant ubuntu24.04 --graphics none --noautoconsole
```

Vérification dans la VM :

```bash
hostnamectl
cloud-init status --wait
```

**Résultat observé :** déploiement automatisé par `scripts/deploy.sh` (même mécanisme
que la commande ci-dessus) pour `bd2c-web`, qui sert de VM de travail :

```text
Static hostname: web01
Virtualization: kvm
Operating System: Ubuntu 24.04.5 LTS
cloud-init status: done
DataSourceNoCloud [seed=/dev/sr0]
```

Les 3 VM de l'inventaire ont été créées à partir de copies indépendantes de
`ubuntu-template-v1.qcow2` (aucun `backing file`).

### Exercice 5 — Utilisateurs et sécurisation SSH

```bash
ssh-keygen -t ed25519 -f ~/.ssh/bd2c_tp2 -C bd2c-tp2
cat ~/.ssh/bd2c_tp2.pub
```

La clé **publique** est injectée dans `ssh_authorized_keys`. La clé **privée** reste
sur l'hôte et n'est jamais versionnée.

**Pourquoi `ssh_pwauth: false` :** l'authentification par mot de passe est désactivée ;
seule la clé SSH est acceptée, ce qui évite les attaques par force brute.

**Test :**

```bash
ssh -i ~/.ssh/bd2c_tp2 etudiant@192.168.122.198
```

**Résultat :** connexion réussie sur `web01` sans mot de passe :

```text
uid=1002(etudiant) gid=1002(etudiant) groups=1002(etudiant),27(sudo)
SUDO_OK
```

La même clé fonctionne sur `db01` et `admin01`.

### Exercice 6 — Configuration automatique du réseau

Fichier : `cloud-init/network-config` (DHCP v2). Exemple statique :
`cloud-init/network-config-static`.

```bash
genisoimage -output seed-reseau.iso -volid cidata -joliet -rock \
  cloud-init/user-data cloud-init/meta-data cloud-init/network-config
```

**DHCP :** interface `enp1s0` en `192.168.122.198/24` (metric 100), passerelle
`192.168.122.1` via DHCP. Le bail est visible avec
`sudo virsh net-dhcp-leases default`.

**Adresse statique proposée :** `192.168.122.200/24`, passerelle `192.168.122.1`.
Vérifier avant utilisation :

```bash
sudo virsh net-dhcp-leases default
```

### Exercice 7 — Paquets, fichiers et commandes

Blocs ajoutés dans `user-data` :

```yaml
package_update: true
packages:
  - nginx
write_files:
  - path: /etc/motd
    content: |
      Laboratoire BD2C — Cloud-Init
    permissions: '0644'
runcmd:
  - [sh, -c, 'systemctl enable --now nginx']
```

Vérification dans la VM :

```bash
systemctl status nginx
curl -s http://localhost | head
cat /etc/motd
```

**Résultat :** `nginx: active`, `curl localhost` renvoie la page HTML Nginx, et
`/etc/motd` contient :

```text
Laboratoire BD2C — Cloud-Init
Instance : bd2c-web (web01) — rôle : web
```

---

## Partie II — Industrialisation et déploiement multi-VM

### Exercice 8 — Profils Cloud-Init réutilisables

| Profil | Rôle | Paquets |
|---|---|---|
| `profiles/web.yml` | web | `nginx` |
| `profiles/db.yml` | db | `postgresql`, `postgresql-contrib` |
| `profiles/admin.yml` | admin | `htop`, `tree`, `vim`, `curl`, `net-tools` |

Un profil est une **donnée d'entrée** (paquets, rôle, service) ; il ne contient pas
l'en-tête `#cloud-config` ni la structure complète du fichier final.

### Exercice 9 — Génération avec Jinja2

```bash
# Sur cette machine, Jinja2 3.1.6 et PyYAML 6.0.3 sont déjà installés.
python3 -c "import jinja2, yaml; print(jinja2.__version__, yaml.__version__)"
# Sinon :
# python3 -m venv ~/bd2c/tp2/.venv
# source ~/bd2c/tp2/.venv/bin/activate
# python -m pip install -r requirements.txt
```

Template : `templates/user-data.j2`.

**Variables :** `hostname`, `username`, `ssh_public_key`, `packages`, `role`, `service`, `name`.
**Boucle :** `{% for pkg in packages %}` … `{% endfor %}`.

**Séparation données / template :** l'inventaire et les profils contiennent les
données ; le template contient la structure. On peut ajouter une VM ou changer un
profil sans réécrire le template.

### Exercice 10 — Inventaire YAML et génération de plusieurs VM

```bash
bash scripts/generate.sh
find output -type f | sort
bash scripts/build-seed.sh
bash scripts/deploy.sh
```

Les VM générées : `bd2c-web` (web01), `bd2c-db` (db01), `bd2c-admin` (admin01).
Chaque `instance-id` est unique (`iid-bd2c-web`, etc.) et chaque disque est une copie
indépendante de l'image de base.

**Résultat :**

```text
output/bd2c-admin/meta-data:instance-id: iid-bd2c-admin
output/bd2c-db/meta-data:instance-id: iid-bd2c-db
output/bd2c-web/meta-data:instance-id: iid-bd2c-web
```

Les 3 VM sont déployées et joignables :

| VM | IP | Hostname |
|---|---|---|
| `bd2c-web` | `192.168.122.198` | `web01` |
| `bd2c-db` | `192.168.122.88` | `db01` |
| `bd2c-admin` | `192.168.122.206` | `admin01` |

Une ISO NoCloud `cidata` a été construite par VM dans `output/<vm>/seed.iso`, puis
copiée dans `/var/lib/libvirt/images/<vm>-seed.iso`.

### Exercice 11 — Diagnostic et dépannage Cloud-Init

```bash
cloud-init status --long
sudo cloud-init analyze show
sudo tail -n 80 /var/log/cloud-init.log
sudo tail -n 80 /var/log/cloud-init-output.log
sudo cloud-init schema --system
```

**Cas d'erreur volontaire :** indentation YAML. En décalant `- default` d'un espace,
`yaml.safe_load` renvoie :

```text
yaml.scanner.ScannerError: mapping values are not allowed here
  in "/tmp/user-data-bad", line 7, column 9
```

Après correction (copie de l'original), la validation renvoie `FIX OK`.
`sudo cloud-init schema --system` valide `user-data` et `network-config`.

> `cloud-init analyze show` doit être lancé avec `sudo` : il lit
> `/var/log/cloud-init.log`, qui appartient à root.

**Pourquoi la même configuration ne se réexécute pas toujours :** cloud-init
enregistre l'`instance-id` déjà traité. Sans changement d'`instance-id` ni
`cloud-init clean`, il considère l'instance comme déjà configurée.

**Datasource vs module :** une erreur de datasource empêche de trouver ou lire
`user-data`/`meta-data` (souvent `NoCloud` / volume `cidata` absent) ; une erreur de
module se produit après la lecture des données (paquet, `runcmd`, réseau…). Les logs
`cloud-init.log` et `cloud-init-output.log` permettent de distinguer les deux.

### Exercice 12 — Mini-projet : infrastructure multi-VM

| VM | Hostname | Rôle | Paquets | Vérification |
|---|---|---|---|---|
| `bd2c-web` | `web01` | web | nginx | `curl localhost` |
| `bd2c-db` | `db01` | db | postgresql | `systemctl status postgresql` |
| `bd2c-admin` | `admin01` | admin | htop, tree, vim… | `htop --version` |

Contraintes respectées : noms et `instance-id` uniques, disques indépendants,
aucune clé privée dans le dépôt, commandes reproductibles, vérification réseau.

**Résultat :**

| VM | Hostname | Rôle | Preuve |
|---|---|---|---|
| `bd2c-web` | `web01` | web | `nginx active`, `curl localhost` OK, `/etc/motd` |
| `bd2c-db` | `db01` | db | PostgreSQL `active`, version 16.15 |
| `bd2c-admin` | `admin01` | admin | `htop 3.3.0`, `tree 2.1.1`, `vim 9.1` |

Chaque VM a reçu son hostname, l'utilisateur `etudiant`, la clé SSH publique et son
rôle via le profil. Les configurations sont générées depuis `inventory/vms.yml` et
`templates/user-data.j2` par `generate.py`.

---

## Livrables

- [x] Arborescence du projet
- [x] `user-data`, `meta-data`, `network-config`
- [x] Trois profils YAML
- [x] Template Jinja2 + `generate.py`
- [x] Inventaire des VM
- [x] Scripts de création et de vérification
- [x] Captures (`docs/images/`)
- [x] Compte rendu

## Captures

| Fichier | Contenu |
|---|---|
| `docs/images/01-vms-et-ip.png` | `virsh list --all` + baux DHCP des 3 VM |
| `docs/images/02-ssh-web-cloud-init.png` | SSH `web01`, `hostnamectl`, `cloud-init status: done` |

![VM et baux DHCP](images/01-vms-et-ip.png)

![SSH web01 et cloud-init](images/02-ssh-web-cloud-init.png)

## Conclusion

Les 12 exercices du TP2 ont été réalisés sur KVM/libvirt avec Cloud-Init/NoCloud.
Les 3 VM (`web01`, `db01`, `admin01`) sont déployées depuis une image généralisée,
avec des disques indépendants, des `instance-id` uniques, un utilisateur commun
`etudiant`, une connexion SSH par clé et des rôles générés automatiquement depuis
l'inventaire YAML et le template Jinja2. Les services Nginx et PostgreSQL sont actifs
et les outils d'administration sont installés. Les configurations et scripts sont
reproductibles ; les fichiers volumineux (`.qcow2`, `.iso`) restent hors du dépôt.
