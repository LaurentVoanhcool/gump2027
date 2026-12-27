"""Mise à jour des fichiers GUMP 2027 depuis GitHub."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
RAW_BASE = "https://raw.githubusercontent.com/LaurentVoanhcool/gump2027/main"
PROTECTED_DIRS = ("data/", ".venv/", ".git/", ".gump-backup/")
PROTECTED_FILES = {".env", "gump-install.log"}


def fetch(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "GUMP-2027-Updater"})
    with urllib.request.urlopen(request, timeout=30) as response:
        return response.read()


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def safe_path(value: str) -> Path:
    path = Path(value)
    if path.is_absolute() or ".." in path.parts:
        raise ValueError(f"Chemin interdit: {value}")
    return path


def protected(value: str) -> bool:
    normalized = value.replace("\\", "/")
    return normalized in PROTECTED_FILES or any(
        normalized.startswith(prefix) for prefix in PROTECTED_DIRS
    )


def main() -> None:
    remote = json.loads(fetch(f"{RAW_BASE}/manifest.json"))
    local_path = ROOT / "manifest.json"
    local = (
        json.loads(local_path.read_text(encoding="utf-8"))
        if local_path.exists()
        else {"updated_at": "", "version": ""}
    )
    if (
        remote.get("updated_at", "") <= local.get("updated_at", "")
        and remote.get("version") == local.get("version")
    ):
        print("GUMP 2027 est déjà à jour.")
        return

    backup_root = ROOT / ".gump-backup"
    changed: list[str] = []
    try:
        for entry in remote.get("files", []):
            relative = safe_path(entry["path"]).as_posix()
            if protected(relative):
                continue
            expected = entry["sha256"]
            target = ROOT / relative
            if target.exists() and digest(target.read_bytes()) == expected:
                continue
            data = fetch(f"{RAW_BASE}/{relative}")
            if digest(data) != expected:
                raise RuntimeError(f"Empreinte invalide pour {relative}")
            if target.exists():
                backup = backup_root / relative
                backup.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(target, backup)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
            changed.append(relative)
        local_path.write_text(
            json.dumps(remote, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
    except Exception:
        backups = backup_root.rglob("*") if backup_root.exists() else []
        for backup in backups:
            if backup.is_file():
                relative = backup.relative_to(backup_root)
                shutil.copy2(backup, ROOT / relative)
        raise
    print(f"Mise à jour terminée: {len(changed)} fichier(s).")


if __name__ == "__main__":
    main()
