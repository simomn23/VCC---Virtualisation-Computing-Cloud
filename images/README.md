# Images produites

Les fichiers réels (`.qcow2`, plusieurs Gio) restent sur l'hôte dans
`/var/lib/libvirt/images/`. Ils ne sont pas versionnés (voir `.gitignore`).

| Image | Généralisée | SHA256 |
|---|---|---|
| `ubuntu-os-capture-v1.qcow2` | non | `5f0b7e41679201ebd2aa470e1fedaba6af7b1967748e8cbe4fe59ec256eb7ef5` |
| `ubuntu-template-v1.qcow2` | oui (`virt-sysprep`) | `8f8e121400482f27b73e73ca716c739d340b809025fcfb4d14311c57bf6b2b6c` |

## Reconstruire les fichiers versionnables

```bash
bash scripts/package_images.sh
```

Le script compresse les images avec `zstd`, les découpe en morceaux de 1900 Mo
et écrit `SHA256SUMS.txt`. Réassemblage :

```bash
cat ubuntu-template-v1.qcow2.zst.part-* | zstd -d -o ubuntu-template-v1.qcow2
```
