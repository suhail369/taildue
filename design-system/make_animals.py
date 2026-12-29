#!/usr/bin/env python3
"""Draws TailDue's animals and puts them into the app as SVG files. Run it after changing a drawing.

Every animal needs five pictures: the face, the face as a cut-out sticker, two paws that hold a card, and the whole animal sitting and waving.
The files are plain SVG, so the same ones can be used on Android.
"""
import json, pathlib, re, shutil

INK = "#211A3B"
CUT = 30  # Width of the white edge of a sticker, half of it on each side of the shape.
assets = pathlib.Path(__file__).resolve().parent.parent / "TailDueKit/Sources/DesignSystem/Animals.xcassets"

DOG = dict(fur="#FFF1DC", back="#A8602E", patch="#C98146", belly="#FFFFFF", paw="#F6DDB6", collar="#FF5A4E")
CAT = dict(fur="#FFA63D", back="#E27A12", patch="#E27A12", belly="#FFF1DC", paw="#FFA63D", collar="#2FA8FF")

def mirrored(shape):
    return f'<g transform="translate(400 0) scale(-1 1)">{shape}</g>'

def line(path, width, color=INK, more=""):
    return f'<path d="{path}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" {more}/>'

def eyes(left, right, y, wide, high, happy):
    if happy: return "".join(line(f"M{x - 18} {y + 6} Q{x} {y - 20} {x + 18} {y + 6}", 9) for x in (left, right))
    return "".join(f'<ellipse cx="{x}" cy="{y}" rx="{wide}" ry="{high}" fill="{INK}"/><circle cx="{x + 5}" cy="{y - 7}" r="5.5" fill="#FFFFFF"/>' for x in (left, right))

def cheeks(left, right, y, color):
    return "".join(f'<ellipse cx="{x}" cy="{y}" rx="18" ry="12" fill="{color}" opacity="0.55"/>' for x in (left, right))

def dog_face(happy=False):
    ear = f'<path d="M118 104 C72 80 30 114 26 178 C23 236 44 276 74 274 C104 270 106 222 120 176 Z" fill="{DOG["back"]}"/>'
    head = "M88 190 C88 110 138 78 200 78 C262 78 312 110 312 190 C312 272 270 312 200 312 C130 312 88 272 88 190 Z"
    return "".join([
        f'<path d="{head}" fill="{DOG["fur"]}"/><clipPath id="head"><path d="{head}"/></clipPath>',
        f'<ellipse cx="258" cy="160" rx="54" ry="72" fill="{DOG["patch"]}" clip-path="url(#head)"/>', ear, mirrored(ear),
        f'<ellipse cx="200" cy="250" rx="60" ry="44" fill="{DOG["belly"]}"/>', cheeks(122, 278, 236, "#FF8E8E"), eyes(156, 244, 188, 14, 18, happy),
        '<path d="M184 264 Q200 258 216 264 V286 A16 16 0 0 1 184 286 Z" fill="#FF7A8A"/>',
        line("M200 246 V258 C190 274 168 272 162 258 M200 258 C210 274 232 272 238 258", 7),
        f'<path d="M176 222 Q200 208 224 222 Q226 242 200 250 Q174 242 176 222 Z" fill="{INK}"/>'])

def cat_face(happy=False):
    ear = f'<path d="M92 184 L98 62 Q100 44 116 54 L198 108 Z" fill="{CAT["fur"]}"/><path d="M114 132 L117 86 L152 110 Z" fill="#FFB9C4" stroke="#FFB9C4" stroke-width="8" stroke-linejoin="round"/>'
    side = line("M92 196 H116 M96 224 H120", 12, CAT["patch"]) + line("M118 246 L62 238 M118 260 L64 268", 4.5, more='opacity="0.7"')
    return "".join([
        ear, mirrored(ear), f'<path d="M80 202 C80 130 130 92 200 92 C270 92 320 130 320 202 C320 276 270 312 200 312 C130 312 80 276 80 202 Z" fill="{CAT["fur"]}"/>',
        line("M200 102 V138 M170 106 V128 M230 106 V128", 14, CAT["patch"]), side, mirrored(side),
        "".join(f'<ellipse cx="{x}" cy="250" rx="36" ry="30" fill="{CAT["belly"]}"/>' for x in (178, 222)), cheeks(128, 272, 244, "#FF6F6F"), eyes(152, 248, 200, 15, 19, happy),
        '<path d="M184 230 H216 Q218 242 200 250 Q182 242 184 230 Z" fill="#F0607A" stroke="#F0607A" stroke-width="4" stroke-linejoin="round"/>',
        line("M200 250 V256 C192 272 172 270 168 256 M200 256 C208 272 228 270 232 256", 6.5)])

def body(look, tail, waves=False):
    legs = "".join(f'<path d="M{x} {top} V530 A28 24 0 0 0 {x + 56} 530 V{top}" fill="{look["fur"]}"/>' for x, top in ((140, 420), (204, 470 if waves else 420)))
    arm = line("M286 366 C326 356 348 326 352 292", 50, look["fur"]) if waves else ""
    return "".join([
        tail, f'<path d="M130 296 C92 372 82 470 92 520 Q96 552 130 552 H270 Q304 552 308 520 C318 470 308 372 270 296 Z" fill="{look["fur"]}"/>',
        f'<ellipse cx="200" cy="360" rx="50" ry="58" fill="{look["belly"]}"/>', legs, line("M200 470 V548 M168 524 V546 M232 524 V546", 7, look["patch"], 'opacity="0.55"'), arm,
        line("M136 300 Q200 344 264 300", 26, look["collar"]), '<circle cx="200" cy="342" r="17" fill="#FFD23F"/>'])

def paws(look):
    return "".join(f'<rect x="{x}" y="10" width="76" height="66" rx="33" fill="{look["paw"]}"/>' + line(f"M{x + 27} 52 V68 M{x + 49} 52 V68", 5, more='opacity="0.55"') for x in (92, 232))

def cut_out(shapes):
    """The same shapes below in white and thicker, which gives an edge along the outline. Thin lines get none, or whiskers would look like fur."""
    solid = re.sub(r'<path [^>]*fill="none"[^>]*/>|<clipPath.*?</clipPath>|<ellipse [^>]*clip-path[^>]*/>', "", shapes)
    solid = re.sub(r' (opacity|stroke|stroke-width|stroke-linejoin)="[^"]*"', "", solid)
    solid = re.sub(r'fill="[^"]*"', 'fill="#FFFFFF"', solid)
    return f'<g stroke="#FFFFFF" stroke-width="{CUT}" stroke-linejoin="round">{solid}</g>{shapes}'

def save(name, width, height, shapes):
    folder = assets / f"{name}.imageset"
    folder.mkdir(parents=True)
    (folder / f"{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}">{shapes}</svg>\n')
    describe(folder, {"images": [{"filename": f"{name}.svg", "idiom": "universal"}], "properties": {"preserves-vector-representation": True}})

def describe(folder, facts):
    (folder / "Contents.json").write_text(json.dumps(facts | {"info": {"author": "xcode", "version": 1}}, indent=2) + "\n")

shutil.rmtree(assets, ignore_errors=True)
assets.mkdir(parents=True)
describe(assets, {})
tails = {"dog": line("M292 520 C372 520 392 452 352 414", 38, DOG["back"]), "cat": line("M288 536 C392 548 408 446 356 410 C330 392 306 414 320 436", 34, CAT["back"])}
for name, draw, look in (("dog", dog_face, DOG), ("cat", cat_face, CAT)):
    face = draw()
    save(f"{name}-face", 400, 360, face)
    save(f"{name}-sticker", 400, 360, cut_out(face))
    save(f"{name}-paws", 400, 90, paws(look))
    save(f"{name}-sit", 430, 580, body(look, tails[name]) + face)
    save(f"{name}-wave", 430, 580, body(look, tails[name], waves=True) + draw(happy=True))
