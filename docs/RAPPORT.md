# Compte rendu — TP n° 2 : Cloud-Init

Nom : **Mohammed** — Master BD2C · FSAC · 2026/2027

Hôte : Windows 11 + WSL2 Ubuntu 26.04 (7,6 Go de RAM). Invitées : Ubuntu Server 24.04.5.
Hyperviseur : KVM/libvirt (TP1). Image de base : `ubuntu-template-v1.qcow2`.

> Les résultats marqués `_à compléter_` sont remplis après exécution des commandes.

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

**Résultat observé :** _à compléter_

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

**Résultat :** _à compléter_

### Exercice 3 — Datasource NoCloud et ISO seed

```bash
cd cloud-init
genisoimage -output ../seed-vm01.iso -volid cidata -joliet -rock user-data meta-data
ls -lh ../seed-vm01.iso
```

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

**Résultat observé :** _à compléter_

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
ssh -i ~/.ssh/bd2c_tp2 etudiant@<IP>
```

**Résultat :** _à compléter_

### Exercice 6 — Configuration automatique du réseau

Fichier : `cloud-init/network-config` (DHCP v2). Exemple statique :
`cloud-init/network-config-static`.

```bash
genisoimage -output ../seed-reseau.iso -volid cidata -joliet -rock \
  user-data meta-data network-config
```

**DHCP :** _à compléter_ (`ip addr`, `ip route`).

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

**Résultat :** _à compléter_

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

**Résultat :** _à compléter_

### Exercice 11 — Diagnostic et dépannage Cloud-Init

```bash
cloud-init status --long
cloud-init analyze show
sudo tail -n 80 /var/log/cloud-init.log
sudo tail -n 80 /var/log/cloud-init-output.log
sudo cloud-init schema --system
```

**Cas d'erreur volontaire :** _à compléter_ (indentation YAML ou nom d'interface).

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

**Résultat :** _à compléter_

---

## Livrables

- [x] Arborescence du projet
- [x] `user-data`, `meta-data`, `network-config`
- [x] Trois profils YAML
- [x] Template Jinja2 + `generate.py`
- [x] Inventaire des VM
- [x] Scripts de création et de vérification
- [ ] Captures (`docs/images/`)
- [x] Compte rendu

## Conclusion

_à compléter après exécution._
