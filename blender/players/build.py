# SPDX-License-Identifier: GPL-2.0-or-later
"""Builds the footballers of the game with Blender.

    blender -b --factory-startup -P blender/players/build.py

makes everything, which takes some minutes. Stages can be named after a `--`
to run only them; each leaves its result in blender/build/players for the
ones that follow:

    sculpt        arms, legs, socks, boots, gloves, collar
    shorts, jersey, jersey_long
                  the clothes, settled on the body by the cloth simulation
    kit           the figure from the neck down: meshes and textures
    head:0 ... head:4
                  one person each: sculpted, then made into mesh and textures
    hair:cropped ... (short, curls, bun, long)
                  one hair style each
    patterns      cloth, skin and digits that the shader lays over all of it

The results go to godot/art/models/players. Nothing is read from elsewhere:
every shape and every texture is made by these scripts.
"""
import os
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True

import bpy

import clothes
import kit
import patterns
import portrait
from hair import STYLES
from people import PEOPLE
from scene import clear

STAGES = {
    'sculpt': kit.sculpt,
    'shorts': clothes.drape_shorts,
    'jersey': lambda: clothes.drape_jersey(False),
    'jersey_long': lambda: clothes.drape_jersey(True),
    'kit': kit.build,
    'patterns': patterns.build,
}
for i in range(len(PEOPLE)):
    STAGES['head:%d' % i] = lambda i=i: portrait.build_head(i)
for style in STYLES:
    STAGES['hair:' + style] = lambda style=style: portrait.build_hair(style)


def main():
    wanted = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if not wanted:
        # Each stage gets a Blender of its own, which keeps memory in bounds.
        for name in STAGES:
            subprocess.run([bpy.app.binary_path, '-b', '--factory-startup', '-P',
                            os.path.abspath(__file__), '--', name], check=True)
        return
    for name in wanted:
        start = time.time()
        clear()
        STAGES[name]()
        print('%s: %.0f s' % (name, time.time() - start), flush=True)


main()
