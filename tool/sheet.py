"""Joins build/screens into contact sheets: python tool/sheet.py out.png a b c"""
import sys
from PIL import Image
out, names = sys.argv[1], sys.argv[2:]
im = [Image.open(f"build/screens/{n}.png").convert("RGB") for n in names]
w = sum(i.width for i in im) + 12 * (len(im) - 1)
s = Image.new("RGB", (w, max(i.height for i in im)), "#777")
x = 0
for i in im:
    s.paste(i, (x, 0)); x += i.width + 12
s.save(out)
