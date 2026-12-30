# SPDX-License-Identifier: GPL-2.0-or-later
"""Writes the meshes of the spectators as one glTF binary file. They have no
skeleton that the game would know of: the numbers of the two bones a vertex
follows, how much it follows the first one and what it is a part of are kept
in its second UV, for match/shaders/spectator.gdshader."""
import json
import struct

import numpy as np

FLOAT, U16 = 5126, 5123


def write_glb(path, meshes):
    """`meshes`: (name, channels, triangles) of each."""
    blob, views, accessors = b'', [], []

    def add(array, kind, component, target, limits=False):
        nonlocal blob
        blob += b'\0' * (-len(blob) % 4)
        data = array.tobytes()
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data), target=target))
        blob += data
        a = dict(bufferView=len(views) - 1, componentType=component, count=len(array), type=kind)
        if limits:
            a['min'], a['max'] = array.min(0).tolist(), array.max(0).tolist()
        accessors.append(a)
        return len(accessors) - 1

    found, nodes = [], []
    for name, c, triangles in meshes:
        def floats(key, kind, limits=False):
            return add(np.asarray(c[key], np.float32), kind, FLOAT, 34962, limits=limits)

        numbers = np.c_[c['bones'][:, 0] + 16 * c['bones'][:, 1], c['part'] + .9 * c['weight']]
        attributes = dict(
            POSITION=floats('position', 'VEC3', True), NORMAL=floats('normal', 'VEC3'),
            TANGENT=floats('tangent', 'VEC4'), TEXCOORD_0=floats('uv', 'VEC2'),
            TEXCOORD_1=add(numbers.astype(np.float32), 'VEC2', FLOAT, 34962))
        index = add(np.asarray(triangles, np.uint16).reshape(-1), 'SCALAR', U16, 34963)
        nodes.append(dict(name=name, mesh=len(found)))
        found.append(dict(name=name, primitives=[dict(attributes=attributes, indices=index)]))
    file = dict(
        asset=dict(version='2.0', generator='Bolzplatz 27, blender/spectators',
                   copyright='Bolzplatz 27 contributors, CC BY-SA 4.0'),
        scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=found,
        accessors=accessors, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    text = json.dumps(file, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    blob += b'\0' * (-len(blob) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(blob)))
        f.write(struct.pack('<I4s', len(text), b'JSON') + text)
        f.write(struct.pack('<I4s', len(blob), b'BIN\0') + blob)
    return len(blob)
