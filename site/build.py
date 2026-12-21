"""Monta o site e o version.json a partir da release mais recente.

Contrato: specs/010-site-and-app-update/contracts/version-json.md.

    python site/build.py --release release.json --out build/site

`release.json` é a resposta de `GET /repos/{dono}/{repositório}/releases/latest`.
"""

import argparse
import html
import json
import re
import shutil
from datetime import datetime, timedelta, timezone
from pathlib import Path

SITE = Path(__file__).resolve().parent
# A mesma lista que vai dentro do APK é a que o site serve em /breeds.json.
BREEDS = SITE.parent / "assets" / "data" / "breeds.json"
SITE_URL = "https://noobs-corp-labs.github.io/Vet_Plus_Mobile/"
REPOSITORY_URL = "https://github.com/Noobs-Corp-Labs/Vet_Plus_Mobile"
MIN_ANDROID_SDK = 24
MIN_ANDROID_NAME = "7.0"
MAX_APK_BYTES = 200 * 1024 * 1024
DEFAULT_NOTES = ["Correções e melhorias."]
# O Brasil não usa horário de verão desde 2019.
BRASILIA = timezone(timedelta(hours=-3))


class ReleaseError(Exception):
    """A release não serve para publicar; o site anterior continua no ar."""


def read_release(release: dict) -> dict:
    """Valida a release e devolve o conteúdo do version.json."""
    version = release["tag_name"]
    if release["draft"] or release["prerelease"]:
        raise ReleaseError(f"A release {version} não está publicada.")
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise ReleaseError(f"A tag {version} não é uma versão x.y.z.")

    name = f"vet-plus-{version}.apk"
    apks = [a for a in release["assets"] if a["name"].endswith(".apk")]
    if [a["name"] for a in apks] != [name]:
        raise ReleaseError(f"A release precisa ter um único APK, o {name}.")
    apk = apks[0]
    url = f"{REPOSITORY_URL}/releases/download/{version}/{name}"
    if apk["browser_download_url"] != url:
        raise ReleaseError(f"Endereço inesperado: {apk['browser_download_url']}")
    if not 0 < apk["size"] <= MAX_APK_BYTES:
        raise ReleaseError(f"Tamanho inesperado: {apk['size']} bytes.")

    digest = re.fullmatch(r"sha256:([0-9a-f]{64})", apk.get("digest") or "")
    body = release["body"] or ""
    written = re.findall(r"\b[0-9a-f]{64}\b", body)
    if not digest or written != [digest[1]]:
        raise ReleaseError("O SHA-256 do APK é diferente do escrito na release.")

    return {
        "schema": 1,
        "version": version,
        "published_at": release["published_at"],
        "notes": read_notes(body),
        "min_android_sdk": MIN_ANDROID_SDK,
        "apk": {"url": url, "size": apk["size"], "sha256": digest[1]},
    }


def read_notes(body: str) -> list[str]:
    """Itens escritos antes do primeiro título: o que muda para quem usa."""
    summary = re.split(r"^#", body, maxsplit=1, flags=re.M)[0]
    notes = re.findall(r"^[-*] +(.+?)\s*$", summary, flags=re.M)
    return notes or DEFAULT_NOTES


def render(template: str, info: dict) -> str:
    published = datetime.fromisoformat(info["published_at"]).astimezone(BRASILIA)
    values = {
        "site_url": SITE_URL,
        "releases_url": f"{REPOSITORY_URL}/releases",
        "apk_url": info["apk"]["url"],
        "sha256": info["apk"]["sha256"],
        "version": info["version"],
        "android": MIN_ANDROID_NAME,
        "date": published.strftime("%d/%m/%Y"),
        "size": f"{round(info['apk']['size'] / 1024 / 1024)} MB",
    }
    values = {key: html.escape(value) for key, value in values.items()}
    values["notes"] = "\n".join(
        f"      <li>{html.escape(note)}</li>" for note in info["notes"]
    )
    return re.sub(r"\{\{(\w+)\}\}", lambda match: values[match[1]], template)


def build(release: dict, out: Path) -> None:
    info = read_release(release)
    page = render((SITE / "template.html").read_text(encoding="utf-8"), info)
    out.mkdir(parents=True, exist_ok=True)
    for folder in ("images", "fonts"):
        shutil.copytree(SITE / folder, out / folder, dirs_exist_ok=True)
    shutil.copy(SITE / "style.css", out)
    shutil.copy(BREEDS, out / "breeds.json")
    (out / "index.html").write_text(page, encoding="utf-8")
    (out / "version.json").write_text(
        json.dumps(info, ensure_ascii=False, indent=2), encoding="utf-8"
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--release", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    arguments = parser.parse_args()
    build(
        json.loads(arguments.release.read_text(encoding="utf-8")),
        arguments.out,
    )
