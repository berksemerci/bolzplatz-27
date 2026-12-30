# SPDX-License-Identifier: GPL-2.0-or-later
"""Builds the people who watch a match at the home ground with Blender.

    blender -b --factory-startup -P blender/spectators/build.py

makes everything, which takes a few minutes. Stages can be named after a `--`
to run only them:

    body:0 ... body:5   one outfit each: sculpted, made into few triangles
    head:0 ... head:5   one head each
    scarf               the scarf
    goods               what is sold in front of the stands
    models              puts these together: people.glb and its two pictures
    poses               how people sit, stand, clap and cheer: poses.exr, .json

The first three leave their results in blender/build/spectators. The rest goes
to godot/art/models/spectators. Faces, hands and most of the hair are those of
the players (blender/players); all else is made here.
"""
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(os.path.dirname(HERE), 'players')]
sys.dont_write_bytecode = True

import bpy
import numpy as np

import atlas
import goods
import outfits
import poses
import shell
from bake import write_webp
from model import write_glb
from scene import clear

ROOT = os.path.dirname(os.path.dirname(HERE))
BUILD = os.path.join(ROOT, 'blender', 'build', 'spectators')
OUT = os.path.join(ROOT, 'godot', 'art', 'models', 'spectators')
PIECES = ['body:%d' % i for i in range(len(outfits.BODIES))] \
    + ['head:%d' % i for i in range(len(outfits.HEADS))] + ['scarf', 'goods']
## Which meshes have what is sold in them, as nobody else wears it and it is
## not worth drawing anything more for it: the apron and the tray go with the
## cap, a cup alone with the scarf.
WITH = {'head_cap': '', 'scarf': 'cup_'}
## The three sets of triangles of each mesh, and what the game knows them by.
SETS = (('near', ''), ('far', '_far'), ('least', '_least'))


def piece(name):
    """Makes one mesh and its square of the pictures."""
    clear()
    kind, _, number = name.partition(':')
    more = {}
    if kind == 'body':
        shells, solids = outfits.body(outfits.BODIES[int(number)], 5 + 7 * int(number))
    elif kind == 'head':
        shells, solids = outfits.head(outfits.HEADS[int(number)])
    elif kind == 'scarf':
        shells, solids = outfits.scarf()
    else:
        shells, carried, cup, solids = goods.everything()
        more = mesh(cup, 'cup_')
    atlas.shades(solids)
    shape, look = atlas.square(shells, solids)
    os.makedirs(BUILD, exist_ok=True)
    np.savez(os.path.join(BUILD, name.replace(':', '_')), shape=shape, look=look, **more,
             **mesh(carried if kind == 'goods' else [s for s, _ in shells]))


def mesh(shells, title=''):
    """The channels and the triangles of some strips, by names that begin with
    `title`."""
    channels, sets = shell.together(shells)
    print('   %s%d triangles, %d far away, at least %d, %d vertices'
          % (title, *(len(s) for s in sets), len(channels['position'])))
    channels.update({key: s for (key, _), s in zip(SETS, sets)})
    return {title + key: a for key, a in channels.items()}


def models():
    """All meshes in one file, all squares in two pictures."""
    os.makedirs(OUT, exist_ok=True)
    names = [b['name'] for b in outfits.BODIES] + [h['name'] for h in outfits.HEADS] + ['scarf']
    shapes, looks, meshes = [], [], []
    keys = ('position', 'normal', 'tangent', 'uv', 'bones', 'weight', 'part')

    def placed(n, d, title=''):
        """The channels of a mesh whose picture is square number `n`."""
        x, y = atlas.cell(n)
        channels = {k: d[title + k] for k in keys}
        channels['uv'] = channels['uv'] / [atlas.ACROSS, atlas.DOWN] + [x, 1 - y - 1 / atlas.DOWN]
        return channels

    sold = np.load(os.path.join(BUILD, 'goods.npz'))
    for n, stage in enumerate(PIECES):
        d = np.load(os.path.join(BUILD, stage.replace(':', '_') + '.npz'))
        shapes.append(d['shape'])
        looks.append(d['look'])
        if stage == 'goods':
            continue
        channels = placed(n, d)
        name = stage.split(':')[0] + '_' + names[n] if ':' in stage else names[n]
        if name.startswith('head_'):
            channels['position'] = outfits.seated(channels['position'])
        sets = {key: d[key] for key, _ in SETS}
        if name in WITH:
            more = placed(len(PIECES) - 1, sold, WITH[name])
            start = len(channels['position'])
            channels = {k: np.concatenate([channels[k], more[k]]) for k in keys}
            sets = {key: np.concatenate([a, sold[WITH[name] + key] + start])
                    for key, a in sets.items()}
        for key, title in SETS:
            used, triangles = np.unique(sets[key], return_inverse=True)
            meshes.append((name + title, {k: a[used] for k, a in channels.items()},
                           triangles.reshape(-1, 3)))
            print('   %s%s: %d triangles' % (name, title, len(sets[key])))
    write_webp(os.path.join(OUT, 'people_shape.webp'), atlas.assemble(shapes), 88)
    write_webp(os.path.join(OUT, 'people_look.webp'), atlas.assemble(looks), 88)
    size = write_glb(os.path.join(OUT, 'people.glb'), meshes)
    print('   people.glb, %d KB' % (size // 1024))


def main():
    wanted = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    if not wanted:
        # Each stage gets a Blender of its own, which keeps memory in bounds.
        for name in PIECES + ['models', 'poses']:
            subprocess.run([bpy.app.binary_path, '-b', '--factory-startup', '-P',
                            os.path.abspath(__file__), '--', name], check=True)
        return
    for name in wanted:
        start = time.time()
        if name == 'models':
            clear()
            models()
        elif name == 'poses':
            clear()
            poses.write(OUT)
        else:
            piece(name)
        print('%s: %.0f s' % (name, time.time() - start), flush=True)


main()
