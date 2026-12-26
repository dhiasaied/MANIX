"""Cuts static weights out of variable fontsource files and merges the
latin and latin-ext subsets:
python tool/make_fonts.py <package files dir> <slug> <Name> 400 500 ..."""
import os, sys, tempfile
from fontTools.merge import Merger
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

src, slug, name, *weights = sys.argv[1:]
for w in weights:
    parts = []
    for subset in ("latin", "latin-ext"):
        f = TTFont(f"{src}/{slug}-{subset}-wght-normal.woff2")
        f.flavor = None
        f = instantiateVariableFont(f, {"wght": int(w)})
        path = os.path.join(tempfile.gettempdir(), f"{slug}-{subset}-{w}.ttf")
        f.save(path)
        parts.append(path)
    Merger().merge(parts).save(f"assets/fonts/{name}-{w}.ttf")
    for p in parts:
        os.remove(p)
