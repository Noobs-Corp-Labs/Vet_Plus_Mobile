import copy
import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

SITE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SITE))

import build  # noqa: E402

RELEASE = json.loads((SITE / "tests" / "release.json").read_text(encoding="utf-8"))


def changed(**fields):
    return {**copy.deepcopy(RELEASE), **fields}


def changed_apk(**fields):
    release = copy.deepcopy(RELEASE)
    release["assets"][0].update(fields)
    return release


class ReadRelease(unittest.TestCase):
    def test_contract(self):
        info = build.read_release(RELEASE)
        self.assertEqual(
            list(info),
            ["schema", "version", "published_at", "notes", "min_android_sdk", "apk"],
        )
        self.assertEqual(info["schema"], 1)
        self.assertEqual(info["version"], "1.2.0")
        self.assertEqual(
            info["notes"], ["Aviso de versão nova & download.", "Segundo <item>."]
        )
        self.assertEqual(info["apk"]["sha256"], "a" * 64)

    def test_refuses_what_is_not_published(self):
        for release in (
            changed(draft=True),
            changed(prerelease=True),
            changed(tag_name="v1.2.0"),
            changed(assets=[]),
            changed(assets=RELEASE["assets"] * 2),
            changed(body="Sem código."),
            changed(body=RELEASE["body"].replace("a" * 64, "b" * 64)),
            changed_apk(name="outro.apk"),
            changed_apk(size=0),
            changed_apk(digest=None),
            changed_apk(browser_download_url="https://exemplo.com/vet-plus-1.2.0.apk"),
        ):
            with self.assertRaises(build.ReleaseError):
                build.read_release(release)

    def test_technical_notes_are_not_shown(self):
        body = f"SHA-256 do APK: `{'a' * 64}`\n\n## What's Changed\n* fix: x"
        self.assertEqual(
            build.read_release(changed(body=body))["notes"], build.DEFAULT_NOTES
        )


class Page(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.folder = tempfile.TemporaryDirectory()
        cls.out = Path(cls.folder.name)
        build.build(RELEASE, cls.out)
        cls.page = (cls.out / "index.html").read_text(encoding="utf-8")

    @classmethod
    def tearDownClass(cls):
        cls.folder.cleanup()

    def test_shows_version_and_escapes_notes(self):
        self.assertIn("Versão 1.2.0 · 20/12/2026 · 55 MB", self.page)
        self.assertIn("Segundo &lt;item&gt;.", self.page)
        self.assertNotIn("{{", self.page)

    def test_local_files_exist(self):
        files = set(re.findall(r"(?:images|fonts)/[\w.-]+", self.page))
        files |= set(re.findall(r"fonts/[\w.-]+", (self.out / "style.css").read_text()))
        self.assertGreater(len(files), 6)
        for file in files:
            self.assertTrue((self.out / file).is_file(), file)

    def test_loads_nothing_from_other_domains(self):
        loaded = re.findall(
            r"<(?:img|script|link|iframe)[^>]+(?:src|href)=\"([^\"]+)", self.page
        )
        self.assertTrue(loaded)
        for address in loaded:
            self.assertNotIn("//", address)

    def test_version_file_matches_the_page(self):
        info = json.loads((self.out / "version.json").read_text(encoding="utf-8"))
        self.assertIn(info["apk"]["url"], self.page)
        self.assertIn(info["apk"]["sha256"], self.page)

    def test_serves_the_same_breed_list_as_the_app(self):
        published = (self.out / "breeds.json").read_bytes()
        shipped = (SITE.parent / "assets" / "data" / "breeds.json").read_bytes()
        self.assertEqual(published, shipped)


if __name__ == "__main__":
    unittest.main()
