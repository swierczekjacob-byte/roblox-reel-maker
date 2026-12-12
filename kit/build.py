#!/usr/bin/env python3
"""Assemble games/<game>/ReelKit.client.lua (one LocalScript for the Studio lane) from the engine's
kit/src/*.lua + kit/ReelRec.lua + the game's own games/<game>/world.lua (its sets and looks).
Run after editing any of them:  python3 kit/build.py <game>      e.g. python3 kit/build.py skip-a-rock"""
import pathlib
import sys

here = pathlib.Path(__file__).parent
game = here.parent / "games" / (sys.argv[1] if len(sys.argv) > 1 else "skip-a-rock")
world = game / "world.lua"
if not world.is_file():
    sys.exit(f"no {world}: every game needs a world.lua (its sets) and a KitCast.server.lua (its cast)")
pieces = sorted((here / "src").glob("*.lua")) + [world]
# world.lua runs where 08_world.lua used to: after 07_load, before 09_lens
pieces.sort(key=lambda p: "08_world.lua" if p == world else p.name)
out = []
for p in pieces:
    out.append(p.read_text())
    if p.name.startswith("05_"):
        rec = (here / "ReelRec.lua").read_text()
        out.append("\n-- ============================================================ ReelRec (inlined from ReelRec.lua by build.py)\n"
                   "local ReelRec = (function()\n" + rec + "\nend)()\n")
(game / "ReelKit.client.lua").write_text("".join(out))
print("wrote", game / "ReelKit.client.lua", sum(s.count("\n") for s in out), "lines")
