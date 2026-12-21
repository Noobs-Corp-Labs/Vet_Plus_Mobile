"""Confere a lista de raças (assets/data/breeds.json) antes de publicá-la.

Contrato: specs/013-breeds-update/contracts/breeds-json.md. As mesmas regras
valem no app (`BreedCatalog.parse`).

    python3 site/validate_breeds.py assets/data/breeds.json
    python3 site/validate_breeds.py assets/data/breeds.json --base antigo.json

Com `--base`, confere também as versões: se qualquer coisa mudou, a versão da
lista e a de cada raça que mudou precisam ter subido. Sai com 0 sem problemas;
com 1, escreve uma linha por problema.
"""

import argparse
import json
import re
import sys
import unicodedata
from pathlib import Path

ID = re.compile(r"[a-z0-9]+(-[a-z0-9]+)*")
DATE = re.compile(r"\d{4}-\d{2}-\d{2}")
BREED_KEYS = {
    "_id", "name", "type", "version", "predominant_colors", "temperament",
    "morphology", "production", "reproduction", "adaptation", "health",
    "efficiency",
}
BLOCKS = ["morphology", "production", "reproduction", "adaptation", "health",
          "efficiency"]


def plain(text: str) -> str:
    """Sem acentos, maiúsculas nem espaços nas pontas."""
    decomposed = unicodedata.normalize("NFD", text.strip().lower())
    return "".join(c for c in decomposed if not unicodedata.combining(c))


def is_int(value) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def is_date(text) -> bool:
    if not isinstance(text, str) or not DATE.fullmatch(text):
        return False
    year, month, day = (int(part) for part in text.split("-"))
    try:
        from datetime import date
        date(year, month, day)
    except ValueError:
        return False
    return True


def check(catalog) -> list[str]:
    """Problemas da lista, sem comparar com outra."""
    if not isinstance(catalog, dict):
        return ["a lista precisa ser um objeto"]
    problems = []
    if catalog.get("schema") != 1:
        problems.append("schema: precisa ser 1")
    if not is_int(catalog.get("version")) or catalog["version"] < 1:
        problems.append("version: inteiro maior ou igual a 1")
    if not is_date(catalog.get("updated_at")):
        problems.append("updated_at: data AAAA-MM-DD")
    breeds = catalog.get("breeds")
    if not isinstance(breeds, list) or not breeds:
        return problems + ["breeds: lista não vazia"]

    ids, names = {}, {}
    for index, breed in enumerate(breeds):
        where = f"breeds[{index}]"
        if not isinstance(breed, dict):
            problems.append(f"{where}: precisa ser um objeto")
            continue
        for key in sorted(set(breed) - BREED_KEYS):
            problems.append(f"{where}: chave desconhecida '{key}'")
        breed_id = breed.get("_id")
        if not isinstance(breed_id, str) or not ID.fullmatch(breed_id):
            problems.append(f"{where}._id: use minúsculas, números e hífens")
        elif breed_id in ids:
            problems.append(f"{where}._id: '{breed_id}' repete breeds[{ids[breed_id]}]")
        else:
            ids[breed_id] = index
        for key in ("name", "type", "temperament"):
            value = breed.get(key)
            if not isinstance(value, str) or not value.strip():
                problems.append(f"{where}.{key}: texto obrigatório")
        name = breed.get("name")
        if isinstance(name, str) and name.strip():
            if plain(name) in names:
                problems.append(
                    f"{where}.name: '{name}' repete breeds[{names[plain(name)]}]"
                )
            else:
                names[plain(name)] = index
        if not is_int(breed.get("version")) or breed["version"] < 1:
            problems.append(f"{where}.version: inteiro maior ou igual a 1")
        colors = breed.get("predominant_colors")
        if not isinstance(colors, list) or not all(isinstance(c, str) for c in colors):
            problems.append(f"{where}.predominant_colors: lista de textos")
        for block in BLOCKS:
            if not isinstance(breed.get(block), dict):
                problems.append(f"{where}.{block}: precisa ser um objeto")
    return problems


def compare(catalog: dict, base) -> list[str]:
    """Problemas de versão em relação à lista publicada."""
    if not isinstance(base, dict) or not isinstance(base.get("breeds"), list):
        return []  # formato antigo ou sem base: nada a comparar
    problems = []

    def content(breed: dict) -> dict:
        return {key: value for key, value in breed.items() if key != "version"}

    old = {b.get("_id"): b for b in base["breeds"] if isinstance(b, dict)}
    changed = False
    for index, breed in enumerate(catalog["breeds"]):
        before = old.get(breed["_id"])
        if before is None:
            changed = True
        elif content(before) != content(breed):
            changed = True
            if not (is_int(before.get("version"))
                    and breed["version"] > before["version"]):
                problems.append(
                    f"breeds[{index}].version: '{breed['_id']}' mudou, "
                    f"a versão precisa ser maior que {before.get('version')}"
                )
    if {b["_id"] for b in catalog["breeds"]} != set(old):
        changed = True
    base_version = base.get("version")
    if is_int(base_version):
        if changed and catalog["version"] <= base_version:
            problems.append(
                f"version: a lista mudou, a versão precisa ser maior que {base_version}"
            )
        if catalog["version"] < base_version:
            problems.append(f"version: não pode ser menor que {base_version}")
    return problems


def main(argv=None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("file", type=Path)
    parser.add_argument("--base", type=Path, help="lista publicada hoje")
    arguments = parser.parse_args(argv)

    try:
        catalog = json.loads(arguments.file.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        print(f"{arguments.file}: {error}")
        return 1
    problems = check(catalog)
    if not problems and arguments.base is not None:
        try:
            base = json.loads(arguments.base.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            base = None  # sem lista anterior (arquivo novo)
        problems = compare(catalog, base)
    for problem in problems:
        print(problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
