"""Copies the chosen screens into docs/screenshots after tool/screens_test.dart
has drawn them: python tool/readme_shots.py"""
import pathlib
from PIL import Image

out = pathlib.Path("docs/screenshots")
out.mkdir(parents=True, exist_ok=True)
names = "welcome home thread_live thread_done live deck site sheet poster game doc templates files colours connections computer dark_home wide_home".split()
for n in names:
    Image.open(f"build/screens/{n}.png").convert("RGB").save(out / f"{n}.png", optimize=True)
