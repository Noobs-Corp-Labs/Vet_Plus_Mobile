import contextlib
import copy
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

SITE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SITE))

import validate_breeds  # noqa: E402

REAL = SITE.parent / "assets" / "data" / "breeds.json"


def breed(breed_id="a", name="A", version=1):
    return {
        "_id": breed_id,
        "name": name,
        "type": "Taurina",
        "version": version,
        "predominant_colors": ["Preta"],
        "temperament": "Calmo",
        "morphology": {},
        "production": {},
        "reproduction": {},
        "adaptation": {},
        "health": {},
        "efficiency": {},
    }


def catalog(*breeds, version=1):
    return {
        "schema": 1,
        "version": version,
        "updated_at": "2026-12-21",
        "breeds": list(breeds) or [breed()],
    }


class Check(unittest.TestCase):
    def test_real_list_is_valid(self):
        data = json.loads(REAL.read_text(encoding="utf-8"))
        self.assertEqual(validate_breeds.check(data), [])
        self.assertEqual(len(data["breeds"]), 12)

    def test_refuses(self):
        broken = {
            "schema": {**catalog(), "schema": 2},
            "version": {**catalog(), "version": 0},
            "bool version": {**catalog(), "version": True},
            "date": {**catalog(), "updated_at": "21/12/2026"},
            "impossible date": {**catalog(), "updated_at": "2026-13-40"},
            "empty": {**catalog(), "breeds": []},
            "id": catalog(breed("Gir_Leiteiro")),
            "repeated id": catalog(breed("a", "A"), breed("a", "B")),
            "repeated name": catalog(breed("a", "Guzerá"), breed("b", "GUZERA")),
            "unknown key": catalog({**breed(), "nome": "x"}),
            "no name": catalog({**breed(), "name": ""}),
            "breed version": catalog(breed(version=0)),
            "block": catalog({**breed(), "health": []}),
            "colors": catalog({**breed(), "predominant_colors": [1]}),
            "not an object": [],
        }
        for label, data in broken.items():
            with self.subTest(label):
                self.assertTrue(validate_breeds.check(data))

    def test_points_at_the_breed(self):
        problems = validate_breeds.check(
            catalog(breed("a", "A"), breed("b", "a"))
        )
        self.assertEqual(len(problems), 1)
        self.assertIn("breeds[1].name", problems[0])


class Compare(unittest.TestCase):
    base = catalog(breed("a", "A"), breed("b", "B"), version=2)

    def problems(self, new):
        return validate_breeds.compare(new, self.base)

    def test_identical_is_fine(self):
        self.assertEqual(self.problems(copy.deepcopy(self.base)), [])

    def test_changed_content_needs_higher_versions(self):
        edited = breed("a", "A")
        edited["temperament"] = "Ativo"
        self.assertTrue(
            self.problems(catalog(edited, breed("b", "B"), version=3)),
            "a versão da raça não subiu",
        )
        edited["version"] = 2
        self.assertTrue(
            self.problems(catalog(edited, breed("b", "B"), version=2)),
            "a versão da lista não subiu",
        )
        self.assertEqual(
            self.problems(catalog(edited, breed("b", "B"), version=3)), []
        )

    def test_new_and_removed_breeds_need_a_new_list_version(self):
        added = catalog(breed("a", "A"), breed("b", "B"), breed("c", "C"))
        self.assertTrue(self.problems({**added, "version": 2}))
        self.assertEqual(self.problems({**added, "version": 3}), [])
        removed = catalog(breed("a", "A"), version=2)
        self.assertTrue(self.problems(removed))
        self.assertEqual(self.problems({**removed, "version": 3}), [])

    def test_version_never_goes_down(self):
        self.assertTrue(self.problems({**copy.deepcopy(self.base), "version": 1}))

    def test_old_format_has_nothing_to_compare(self):
        self.assertEqual(validate_breeds.compare(catalog(), [{"_id": "a"}]), [])


class Command(unittest.TestCase):
    def run_main(self, data, base=None):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "breeds.json"
            path.write_text(json.dumps(data), encoding="utf-8")
            args = [str(path)]
            if base is not None:
                other = Path(folder) / "base.json"
                other.write_text(json.dumps(base), encoding="utf-8")
                args += ["--base", str(other)]
            with contextlib.redirect_stdout(io.StringIO()):
                return validate_breeds.main(args)

    def test_exit_codes(self):
        self.assertEqual(self.run_main(catalog()), 0)
        self.assertEqual(self.run_main({**catalog(), "schema": 3}), 1)
        self.assertEqual(self.run_main(catalog(), base=catalog()), 0)
        self.assertEqual(
            self.run_main(catalog(breed("a", "A2")), base=catalog()), 1
        )


if __name__ == "__main__":
    unittest.main()
