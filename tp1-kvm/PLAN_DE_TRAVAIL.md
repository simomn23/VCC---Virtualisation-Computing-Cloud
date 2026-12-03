# TP 1 — Plan de travail : Virtualisation avec KVM / QEMU / libvirt

> Méthode : **une partie à la fois, pas à pas**. Je prépare les commandes et les explications, tu les exécutes dans le terminal Ubuntu, tu me renvoies les sorties, on valide l'étape, puis on passe à la suite.
>
> Après ton déjeuner, on commence par la **Partie A, exercices 1 et 2**.

---

## 1. Ce que j'ai trouvé sur ton PC (inventaire réel)

| Élément | Résultat observé | Commentaire simple |
|---|---|---|
| Système Windows | Windows 11 Famille, build 26300 | La machine physique est Windows |
| Processeur | Intel Core i7-13620H, 10 cœurs / 16 threads | Assez puissant pour 2 VM |
| Mémoire RAM | 16 Go (15,6 Go visibles) | Conforme au TP (16 Go recommandés) |
| Espace disque | ~954 Go libres | Largement suffisant |
| Virtualisation dans WSL | VT-x exposé (`vmx` présent 32 fois), `/dev/kvm` existe | KVM peut fonctionner en **imbriqué** |
| Modules noyau | `kvm_intel`, `kvm`, `irqbypass` chargés | Le moteur KVM est bien là |
| Distribution Linux | **WSL2 Ubuntu 26.04 LTS** | Le TP parle d'Ubuntu 24.04 : on suivra le parcours Ubuntu avec petites adaptations |
| Utilisateur WSL | `mohammed`, dans les groupes `sudo`, `libvirt`, `kvm` | Tu peux lancer les commandes de virtualisation |
| Outils déjà installés | `virsh`, `virt-install`, `virt-clone`, `qemu-img`, `virt-sysprep`, `genisoimage`, `cloud-init` | Rien à installer pour la partie A |
| Service libvirtd | **actif** | Le gestionnaire de VM tourne |
| Réseau libvirt | `default` actif + démarrage auto | Le NAT du TP est déjà prêt |
| VM existantes | aucune | On part de zéro |
| ISO présentes | `C:\Users\prog7\Downloads\Rocky-10.2-x86_64-dvd1.iso` (9,5 Go) | Le TP demande Ubuntu 24.04 Server **ou** Rocky 9 Minimal : il manque la bonne ISO, il faudra la télécharger ou décider d'une adaptation |

**Point important :** ton Linux est dans WSL2, donc on travaillera dans le terminal **Ubuntu (WSL)**, pas dans Windows. Les commandes avec `sudo` te demanderont **ton mot de passe Ubuntu** (celui que tu as créé quand tu as installé WSL). Je ne peux pas le taper à ta place.

---

## 2. Les 5 mots à connaître avant de toucher au clavier

| Mot | Explication très simple |
|---|---|
| **KVM** | Le moteur dans le noyau Linux qui rend la virtualisation rapide. |
| **QEMU** | Il fabrique l'« ordinateur virtuel » : processeur, disque, carte réseau. |
| **libvirt** | Le gestionnaire : il démarre/arrête les VM et garde leur configuration (XML). |
| **virsh** | La commande pour piloter libvirt (liste, démarrage, arrêt, infos). |
| **virt-install / virt-clone** | Créer une VM / copier une VM. |

Et les 4 objets du TP :

- **ISO** = le DVD d'installation. On s'en sert **une fois**, pour installer l'OS.
- **Disque vide QCOW2/RAW** = un disque neuf, sans système dessus. Il ne démarre pas tout seul.
- **Image d'OS** = une copie d'un disque où Linux est **déjà installé**. Elle peut démarrer.
- **Clone** = une copie d'une VM existante (disque indépendant).
- **Template** = une image **préparée** pour créer beaucoup de VM propres, chacune avec sa propre identité.

> Mémo : *ISO = installer*, *disque vide = contenant*, *image = système dedans*, *template = modèle prêt à dupliquer*.

---

## 3. Le plan en 8 parties

| Partie | Exercices | Objectif en une phrase | Durée | validation |
|---|---|---|---|---|
| **A** | 1–2 | Vérifier que KVM et les outils fonctionnent | 40 min | Validation A |
| **B** | 3–5 | Créer la VM `ubuntu-vm01` depuis une ISO et l'administrer | 75 min | Validation B |
| **C** | 6 | Cloner cette VM et voir ce qui est copié ou changé | 50 min | Validation C |
| **D** | 7–8 | Capturer le système installé, puis le réimporter | 55 min | Validation D |
| **E** | 9 | Nettoyer une **copie** pour en faire un template | 55 min | Validation E |
| **F** | 10 | Déployer `app01` et `app02` distinctes depuis le template | 65 min | Validation F |
| **G** | 11 | Comparer RAW et QCOW2 sur des disques vides | 30 min | Validation G |
| **H** | 12 | Choisir clone / template / image selon 8 cas réels | 20 min | Synthèse |

### Déroulé pas à pas

**Partie A — Préparer l'environnement**
1. A1 : lancer `lscpu`, `grep -Eoc '(vmx|svm)' /proc/cpuinfo`, `lsmod | grep kvm`, `test -e /dev/kvm && ls -l /dev/kvm`, `df -h /var/lib/libvirt`.
2. A2 : vérifier les outils (`command -v ...`) et la connexion `virsh -c qemu:///system list --all`.
3. A3 : définir les variables de travail (`PREFIX=ubuntu`, `OSVAR=ubuntu24.04`, `VM=ubuntu-vm01`, etc.) et créer `$HOME/tp1-kvm/preuves`.
4. noter les réponses aux questions de la partie A.
5. ✅ On passe à B seulement si tout répond correctement.

**Partie B — Créer et administrer la VM**
1. B1 : choisir/télécharger la bonne ISO, la copier dans `/var/lib/libvirt/boot`, vérifier le réseau `default`.
2. B2 : `virt-install` avec 2 vCPU, 2048 Mio de RAM, disque QCOW2 15 Gio, VirtIO, NAT.
3. B3 : dans la VM : hostname `srv-source`, DHCP, SSH, pas de chiffrement, compte pédagogique.
4. B4 : sur l'hôte : `dominfo`, `domblklist`, `domiflist`, `dumpxml` → preuve `source.xml`.
5. B5 : dans la VM : installer `cloud-init`, `qemu-guest-agent`, `openssh-server`, créer `/opt/tp1/version.txt`.
6. B6 : tester `shutdown` puis `start`, répondre aux 5 questions.
7. ✅ VM démarrable + fichier témoin présent.

**Partie C — Cloner**
1. Arrêter la source et **attendre** l'état `shut off`.
2. `virt-clone --original ubuntu-vm01 --name ubuntu-vm02 --file .../ubuntu-vm02.qcow2`.
3. Comparer UUID, MAC, disque, puis démarrer et comparer hostname, machine-id, IP, empreinte SSH.
4. Test d'indépendance : créer `/opt/tp1/clone.txt` dans le clone, vérifier qu'il n'existe pas dans la source.
5. ✅ Arrêter le clone avant de continuer.

**Partie D — Image d'OS**
1. Arrêter la source, convertir son disque en `ubuntu-os-capture-v1.qcow2` (nouveau nom).
2. `qemu-img info`, `qemu-img check`, `sha256sum`, fiche d'image.
3. Faire une copie de travail et créer `ubuntu-restore01` avec `--import`.
4. Vérifier dans la VM restaurée : `/etc/os-release`, `/opt/tp1/version.txt`.
5. ✅ La capture est une vraie image d'OS, pas un disque vide.

**Partie E — Template**
1. Dans la source : configurer cloud-init en NoCloud, vérifier DHCP, nettoyer les données propres, `cloud-init clean --logs --seed`, `poweroff`.
2. Sur l'hôte : faire une **copie** du disque, puis `virt-sysprep` (machine-id, ssh-hostkeys, udev, logs, tmp, bash-history).
3. `qemu-img check`, `sha256sum`, fiche `template-v1`.
4. ✅ La source n'a pas été modifiée et la référence est nettoyée.

**Partie F — Déployer app01 / app02**
1. Créer une clé SSH dédiée `~/.ssh/tp1_kvm`.
2. Pour chaque instance : copier le template, créer `meta-data` + `user-data`, générer l'ISO `cidata`.
3. `virt-install --import` avec le disque + le seed.
4. Vérifier `cloud-init status`, hostname, machine-id, clé SSH hôte, `/etc/tp-instance`, `/opt/tp1/version.txt`.
5. Remplir le tableau comparatif et vérifier que le template n'a pas changé (`sha256sum -c`).
6. ✅ Deux VM avec des identités distinctes.

**Partie G — Formats**
1. Créer `disque-raw.img` et `disque-qcow2.qcow2` de 5 Gio.
2. Comparer `qemu-img info`, `ls -lh`, `du -h`.
3. Convertir RAW en QCOW2 et `qemu-img compare`.
4. Répondre aux 6 questions.

**Partie H — Choix**
1. Traiter les 8 situations.
2. Écrire la conclusion : « Je choisis un clone quand…, un template quand…, une image quand… ».

---

## 4. Règles de sécurité du TP (à respecter partout)

1. Ne jamais copier ou convertir un disque pendant que la VM tourne.
2. `virsh shutdown` ne bloque pas : vérifier l'état `shut off` avant la suite.
3. Ne jamais généraliser l'unique copie d'un disque important.
4. Ne jamais attacher le même disque à deux VM en même temps.
5. Ne pas écraser un fichier existant : choisir un nouveau nom.
6. Ne pas mettre de secrets ou de données personnelles dans un template.
7. Ne pas confondre clé SSH **hôte** (identifie le serveur) et clé SSH **utilisateur** (authentifie une personne).

---

## 5. Ce que tu me renvoies après chaque étape

- les **sorties de commandes** (copie-coller du terminal Ubuntu), même courtes ;
- les valeurs des tableaux (vraies, relevées sur ta machine) ;
- les messages d'erreur exacts si ça bloque ;
- une phrase : « je comprends / je ne comprends pas » sur ce qu'on vient de faire.

Je t'explique ensuite avec des mots simples avant de passer à l'étape suivante.

---

## 6. État d’avancement (26/11/2026)

| Étape | Exercice | État |
|---|---|---|
| A1 / A2 / A3 | ex. 1 et 2 | ✅ terminés |
| B1 | ex. 3 | ✅ terminé (ISO + réseau `default`) |
| B2 | ex. 4 — création | ✅ terminé |
| B3 | ex. 4 — installation | ✅ terminé (`srv-source login:`, IP 192.168.122.129) |
| B4 | ex. 5 — administration | ✅ terminé (`preuves/source.xml`) |
| B5 | ex. 5 — invité | ✅ terminé (cloud-init, guest agent, `/opt/tp1/version.txt` = v1) |
| B6 | ex. 5 — cycle de vie | ✅ terminé (shutdown → start, SSH et agent OK) |
| C1 | ex. 6 — arrêt source | ✅ terminé |
| C2 | ex. 6 — création clone | ✅ terminé (`ubuntu-vm02`, MAC `52:54:00:fa:cd:c9`) |
| C3 | ex. 6 — démarrage clone | ✅ terminé |
| C4 | ex. 6 — IP clone | ✅ terminé (`192.168.122.129/24`) |
| C5 | ex. 6 — identités | ✅ terminé (hostname `srv-source`, machine-id et clés SSH copiés) |
| C6 | ex. 6 — indépendance disques | ✅ terminé (`clone.txt` seulement dans le clone) |
| D1a | ex. 7 — arrêt source | ✅ terminé (`shut off` au réveil) |
| D1b | ex. 7 — capture | ✅ terminé (`sudo qemu-img convert`, 100 %) |
| D1c | ex. 7 — info | ✅ terminé (qcow2, 15 Gio, 3,56 Gio, pas de backing file) |
| D1d | ex. 7 — check | ✅ terminé (`No errors were found`) |
| D1e | ex. 7 — sha256sum | ✅ terminé (`5f0b7e41…7ef5`) |
| D1f | ex. 7 — fiche image | ✅ terminé (compte rendu mis à jour) |
| D2a | ex. 8 — copie de travail | ✅ terminé (`sudo cp`) |
| D2b | ex. 8 — création `--import` | ✅ terminé (`running`) |
| D2c | ex. 8 — IP | ✅ terminé (`192.168.122.162/24`) |
| D2d | ex. 8 — vérifications VM | ✅ terminé (Ubuntu 24.04.5, `v1`, `srv-source`, machine-id) |
| Arrêt `ubuntu-restore01` | ex. 8 — consigne finale | ✅ terminé (`shut off`) |
| Récap D | ex. 7 + 8 | ✅ terminé (compte rendu) |
| E1 | ex. 9 — démarrage source seule | ✅ terminé (`running`) |
| E2 | ex. 9 — vérification outils | ✅ terminé (cloud-init 26.2, ssh + agent actifs) |
| E3 | ex. 9 — contrôle réseau | ✅ terminé (DHCP `enp1s0`, pas de MAC imposée) |
| E4 | ex. 9 — config NoCloud | ✅ terminé (`99-z-tp.cfg`, `--seed` confirmé) |
| E5 | ex. 9 — `clean` + `poweroff` | ✅ terminé (`shut off`, pas de redémarrage) |
| E6 | ex. 9 — copie template | ✅ terminé (`ubuntu-template-v1.qcow2`, 100 %) |
| E7 | ex. 9 — `virt-sysprep` | ✅ terminé (6 opérations ; noyau WSL installé pour supermin) |
| E8 | ex. 9 — check / info / sha256 | ✅ terminé (`8f8e1214…2b6c`) |
| E9 | ex. 9 — fiche + validation | ✅ terminé (compte rendu §6) |
| F1 | ex. 10 — clé utilisateur | ✅ terminé (`~/.ssh/tp1_kvm`) |
| F2 | ex. 10 — disque app01 + sysprep | ✅ terminé |
| F3 | ex. 10 — seed + ISO app01 | ✅ terminé (rewrite python après bug tabulation) |
| F4 | ex. 10 — VM app01 | ✅ terminé (`192.168.122.182/24`) |
| F5 | ex. 10 — vérifs app01 | ✅ terminé (hostname, machine-id, clé hôte, `v1`) |
| F6 | ex. 10 — app02 complète | ✅ terminé (`192.168.122.87/24`) |
| F7 | ex. 10 — tableau + sha256 du template | ✅ terminé (template `OK`) |
| F8 | ex. 10 — 5 questions + validation | ✅ terminé (compte rendu §7) |
| G1 | ex. 11 — création RAW + QCOW2 | ✅ terminé (5 GiB virtuels, 4 KiB / 196 KiB réels) |
| G2 | ex. 11 — `ls -lh` vs `du -h` | ✅ terminé (5.0G/4.0K vs 193K/196K) |
| G3 | ex. 11 — conversion + compare | ✅ terminé (`Images are identical.`) |
| G4 | ex. 11 — notions + 6 questions | ✅ terminé (compte rendu §8) |
| H1 | ex. 12 — 8 études de cas | ✅ terminé (choix / justification / risque / vérification) |
| H2 | ex. 12 — conclusion clone/template/image | ✅ terminé (compte rendu §11) |
| Annexe | 10 captures d’écran légendées | ✅ terminé (`preuves-images/`, compte rendu §12) |

**Fin du TP — toutes les parties A → H sont terminées et validées.** Aucune commande supplémentaire n'est nécessaire. Le compte rendu `COMPTE_RENDU_TP1.md` est complet (§1 à §12, difficultés, conclusion et annexe de 10 captures d’écran légendées) et ce plan est à jour.

État final des VM : **les cinq sont `shut off`** (`ubuntu-app01`, `ubuntu-app02`, `ubuntu-restore01`, `ubuntu-vm01`, `ubuntu-vm02`). Les instances ont été éteintes par l'utilisateur après la preuve « pas de conflit réseau » de F7. Le template `ubuntu-template-v1.qcow2` est inchangé (`sha256sum -c` = OK). Aucune commande supplémentaire n'est nécessaire.

Fichiers de travail :
- ce plan : `TP1-KVM\PLAN_DE_TRAVAIL.md`
- compte rendu à remplir : `TP1-KVM\COMPTE_RENDU_TP1.md`
