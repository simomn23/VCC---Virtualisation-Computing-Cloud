# Images

## Image de base

Toutes les VM du TP2 partent de l'image généralisée du TP1 :

```
/var/lib/libvirt/images/ubuntu-template-v1.qcow2
SHA256 : 8f8e121400482f27b73e73ca716c739d340b809025fcfb4d14311c57bf6b2b6c
```

Elle n'est **jamais** démarrée ni modifiée : chaque VM reçoit une copie indépendante
(`cp --reflink=auto`), sans `backing file`.

## Seeds NoCloud

Une ISO `cidata` est construite par VM dans `output/<vm>/seed.iso`, puis copiée
dans `/var/lib/libvirt/images/<vm>-seed.iso` au déploiement.

## Fichiers volumineux

Les `.qcow2` et `.iso` ne sont pas versionnés (voir `.gitignore`).
