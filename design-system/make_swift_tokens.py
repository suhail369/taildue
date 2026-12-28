#!/usr/bin/env python3
"""Writes the app's colours, spacing and corner sizes from tokens.json. Run it after changing a token."""
import json, pathlib, re

root = pathlib.Path(__file__).resolve().parent
tokens = json.loads((root / "project/tokens.json").read_text())

def name(token):
    first, *rest = token.split("-")
    return first + "".join(part.capitalize() for part in rest)

lines = ["// Written by design-system/make_swift_tokens.py from tokens.json. Change the token there, not here.", "import SwiftUI", "", "nonisolated extension Color {"]
for token in tokens["color"]["tokens"]:
    light, dark = (token["value"][mode].lstrip("#") for mode in ("light", "dark"))
    lines += [f"    /// {token['usage']}", f"    public static let {name(token['name'])} = Color(light: 0x{light}, dark: 0x{dark})"]
lines += ["}", ""]
for title, group, prefix in (("Space", "spacing", "space-"), ("Radius", "radius", "radius-")):
    lines.append(f"nonisolated public enum {title} {{")
    for token in tokens[group]["tokens"]:
        short = token["name"].removeprefix(prefix)
        lines += [f"    /// {token['usage']}", f"    public static let {'s' + short if short.isdigit() else name(short)}: CGFloat = {re.sub('px$', '', token['value'])}"]
    lines += ["}", ""]
(root.parent / "TailDueKit/Sources/DesignSystem/Tokens.swift").write_text("\n".join(lines))
