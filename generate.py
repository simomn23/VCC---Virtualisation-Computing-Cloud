#!/usr/bin/env python3
"""Génère user-data / meta-data / network-config pour chaque VM de l'inventaire."""
from __future__ import annotations

import sys
from pathlib import Path

import yaml
from jinja2 import Environment, FileSystemLoader

ROOT = Path(__file__).resolve().parent
INVENTORY_FILE = ROOT / "inventory" / "vms.yml"
TEMPLATE_DIR = ROOT / "templates"
OUTPUT_DIR = ROOT / "output"
NETWORK_CONFIG = ROOT / "cloud-init" / "network-config"
KEY_FILE = Path.home() / ".ssh" / "bd2c_tp2.pub"


def fail(message: str) -> "NoReturn":
    sys.exit(f"ERREUR : {message}")


if not KEY_FILE.exists():
    fail(
        f"clé publique introuvable : {KEY_FILE}\n"
        "Lance : ssh-keygen -t ed25519 -f ~/.ssh/bd2c_tp2 -C bd2c-tp2"
    )

key = KEY_FILE.read_text(encoding="utf-8").strip()
inventory = yaml.safe_load(INVENTORY_FILE.read_text(encoding="utf-8"))
if not inventory or "vms" not in inventory:
    fail(f"inventaire invalide : {INVENTORY_FILE}")

env = Environment(
    loader=FileSystemLoader(TEMPLATE_DIR),
    autoescape=False,
    trim_blocks=True,
    lstrip_blocks=True,
)
template = env.get_template("user-data.j2")

seen_names: set[str] = set()
seen_ids: set[str] = set()
count = 0

for vm in inventory["vms"]:
    name = vm["name"]
    if name in seen_names:
        fail(f"nom de VM dupliqué : {name}")
    seen_names.add(name)

    profile_file = ROOT / "profiles" / f"{vm['profile']}.yml"
    if not profile_file.exists():
        fail(f"profil introuvable : {profile_file}")
    profile = yaml.safe_load(profile_file.read_text(encoding="utf-8"))
    if not profile or "packages" not in profile:
        fail(f"le profil {profile_file} doit contenir une liste packages")

    instance_id = f"iid-{name}"
    if instance_id in seen_ids:
        fail(f"instance-id dupliqué : {instance_id}")
    seen_ids.add(instance_id)

    target = OUTPUT_DIR / name
    target.mkdir(parents=True, exist_ok=True)

    user_data = template.render(**vm, **profile, ssh_public_key=key)
    (target / "user-data").write_text(user_data, encoding="utf-8")
    (target / "meta-data").write_text(
        f"instance-id: {instance_id}\nlocal-hostname: {vm['hostname']}\n",
        encoding="utf-8",
    )
    if NETWORK_CONFIG.exists():
        (target / "network-config").write_text(
            NETWORK_CONFIG.read_text(encoding="utf-8"), encoding="utf-8"
        )
    count += 1
    print(f"OK  {target.relative_to(ROOT)}")

print(f"\n{count} VM générées dans {OUTPUT_DIR.relative_to(ROOT)}/")
