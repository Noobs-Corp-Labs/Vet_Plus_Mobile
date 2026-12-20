"""O site usa os tokens do app: lib/theme/vet_plus_theme.dart."""

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CSS = (ROOT / "site" / "style.css").read_text(encoding="utf-8")
THEME = (ROOT / "lib" / "theme" / "vet_plus_theme.dart").read_text(encoding="utf-8")
LIGHT, DARK = re.findall(r":root \{(.*?)\}", CSS, flags=re.S)

COLORS = {
    "background": "brandBackground",
    "surface": "surface",
    "text": "labelText",
    "muted": "sectionLabel",
    "primary": "brandGreen",
    "on-primary": "onHighlight",
    "link": "secondaryAction",
    "border": "fieldBorderSubtle",
}


def variables(block):
    return dict(re.findall(r"--([\w-]+): (\S+);", block))


def luminance(color):
    channels = [int(color[i : i + 2], 16) / 255 for i in (1, 3, 5)]
    linear = [
        c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4 for c in channels
    ]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(a, b):
    high, low = sorted((luminance(a), luminance(b)), reverse=True)
    return (high + 0.05) / (low + 0.05)


class Style(unittest.TestCase):
    def test_colors_come_from_the_app(self):
        light = variables(LIGHT)
        dark = {**light, **variables(DARK)}
        for name, token in COLORS.items():
            values = re.findall(rf"\b{token}: Color\(0xFF([0-9A-F]{{6}})\)", THEME)
            self.assertEqual([light[name], dark[name]], [f"#{v}" for v in values], name)

    def test_radius_comes_from_the_app(self):
        light = variables(LIGHT)
        for name, token in (("button", "radiusButton"), ("card", "radiusCard")):
            value = re.search(rf"\b{token}: (\d+),", THEME)[1]
            self.assertEqual(light[f"radius-{name}"], f"{value}px")

    def test_contrast_in_both_themes(self):
        light = variables(LIGHT)
        for theme in (light, {**light, **variables(DARK)}):
            for text in ("text", "muted", "link"):
                for background in ("background", "surface"):
                    self.assertGreaterEqual(
                        contrast(theme[text], theme[background]), 4.5
                    )
            self.assertGreaterEqual(
                contrast(theme["on-primary"], theme["primary"]), 4.5
            )


if __name__ == "__main__":
    unittest.main()
