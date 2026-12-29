#!/usr/bin/env python3
"""Measures every pair of colours that is used together, in light and dark. Stops with an error when one is too weak to read."""
import json, pathlib, sys

tokens = json.loads((pathlib.Path(__file__).resolve().parent / "project/tokens.json").read_text())
colors = {token["name"]: token["value"] for token in tokens["color"]["tokens"]}
pets = ["pet-sky", "pet-lilac", "pet-rose", "pet-sand", "pet-slate"]
pages = ["ground", "surface", "panel"]

# Words need 4.5, and icons and the borders of controls 3.
words = {
    "text": pages + pets + ["tile-green", "tile-yellow", "tile-pink", "park-sky", "park-gold", "park-gold-low", "overdue-soft", "soon-soft", "ink-soft", "given-soft"],
    "text-quiet": pages, "ink": pages + ["ink-soft"], "on-ink": ["action", "leaf-top"], "on-deep": ["ink-deep"],
    "given": ["ground", "surface", "given-soft"], "soon": ["ground", "surface", "soon-soft"], "overdue": ["ground", "surface", "overdue-soft"],
    "on-paper": ["paper"], "on-paper-quiet": ["paper"], "stamp": ["paper"], "on-toast": ["toast"], "toast-action": ["toast"],
}
edges = {"line-strong": pages, "ink": pages, "on-paper": ["paper"]}

def light(color):
    parts = [int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    red, green, blue = (part / 12.92 if part <= 0.03928 else ((part + 0.055) / 1.055) ** 2.4 for part in parts)
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue

def contrast(one, other):
    bright, dim = sorted((light(one), light(other)), reverse=True)
    return (bright + 0.05) / (dim + 0.05)

results = [(contrast(colors[front][mode], colors[back][mode]) / least, front, back, mode, least)
           for least, pairs in ((4.5, words), (3, edges)) for front, backs in pairs.items() for back in backs for mode in ("light", "dark")]
# A sticker is the same in dark mode, so its strip has the light colour of the pet there too.
results += [(contrast(colors["on-paper"]["light"], colors[pet]["light"]) / 4.5, "on-paper", pet, "both", 4.5) for pet in pets]
weak = sorted(result for result in results if result[0] < 1)
closest = min(results)
print(f"{len(results)} pairs. The closest is {closest[1]} on {closest[2]} in {closest[3]}: {closest[0] * closest[4]:.2f}, and it needs {closest[4]}.")
for share, front, back, mode, least in weak:
    print(f"Too weak: {front} on {back} in {mode} has {share * least:.2f}, and it needs {least}.")
sys.exit(1 if weak else 0)
