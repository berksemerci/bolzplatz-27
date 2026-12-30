# SPDX-License-Identifier: GPL-2.0-or-later
"""Writes a skinned mesh as a glTF binary file. The bones, their pose and the
channels a mesh carries are ours alone, so a small writer is simpler to trust
than a general exporter."""
import json
import struct

import numpy as np

from skinning import BONES, bind_pose

FLOAT, U8, U16, U32 = 5126, 5121, 5123, 5125


def write(path, name, channels, triangles):
    """`channels`: arrays with one row for each vertex: position, normal,
    tangent (4), uv, bones (4), weights (4), and if wanted uv2 and colour (4,
    from 0 to 1). All in the axes of the game. `move:NAME` and `turn:NAME` say
    how far position and normal go when the shape NAME is at full strength."""
    blob, views, accessors = b'', [], []

    def add(array, kind, component, target=None, normalized=False, limits=False):
        nonlocal blob
        blob += b'\0' * (-len(blob) % 4)
        data = array.tobytes()
        view = dict(buffer=0, byteOffset=len(blob), byteLength=len(data))
        if target:
            view['target'] = target
        views.append(view)
        blob += data
        a = dict(bufferView=len(views) - 1, componentType=component, count=len(array), type=kind)
        if normalized:
            a['normalized'] = True
        if limits:
            a['min'], a['max'] = array.min(0).tolist(), array.max(0).tolist()
        accessors.append(a)
        return len(accessors) - 1

    def floats(key, kind, limits=False):
        return add(np.asarray(channels[key], np.float32), kind, FLOAT, 34962, limits=limits)

    w = np.round(np.asarray(channels['weights']) * 255).astype(int)
    w[:, 0] += 255 - w.sum(1)
    attributes = dict(
        POSITION=floats('position', 'VEC3', True), NORMAL=floats('normal', 'VEC3'),
        TANGENT=floats('tangent', 'VEC4'), TEXCOORD_0=floats('uv', 'VEC2'),
        JOINTS_0=add(np.asarray(channels['bones'], np.uint8), 'VEC4', U8, 34962),
        WEIGHTS_0=add(w.astype(np.uint8), 'VEC4', U8, 34962, True))
    if 'uv2' in channels:
        attributes['TEXCOORD_1'] = floats('uv2', 'VEC2')
    if 'colour' in channels:
        c = np.round(np.clip(channels['colour'], 0, 1) * 255).astype(np.uint8)
        attributes['COLOR_0'] = add(c, 'VEC4', U8, 34962, True)
    def few(array):
        """Numbers of which most are 0: only the others are written."""
        array = np.asarray(array, np.float32)
        rows = np.nonzero(np.abs(array).max(1) > 0)[0]
        if not len(rows):
            rows = np.array([0])
        places = add(rows.astype(np.uint16), 'SCALAR', U16)
        values = add(array[rows], 'VEC3', FLOAT)
        a = dict(componentType=FLOAT, count=len(array), type='VEC3',
                 min=np.minimum(array.min(0), 0).tolist(), max=np.maximum(array.max(0), 0).tolist(),
                 sparse=dict(count=len(rows),
                             indices=dict(bufferView=accessors[places]['bufferView'],
                                          componentType=U16),
                             values=dict(bufferView=accessors[values]['bufferView'])))
        del accessors[-2:]
        accessors.append(a)
        return len(accessors) - 1

    shapes = [k[5:] for k in channels if k.startswith('move:')]
    targets = [dict(POSITION=few(channels['move:' + k]), NORMAL=few(channels['turn:' + k]))
               for k in shapes]
    index = add(np.asarray(triangles, np.uint32).reshape(-1), 'SCALAR', U32, 34963)

    binds = [bind_pose(b) for b in BONES]
    inverse = np.stack([np.linalg.inv(m).T for m in binds]).astype(np.float32)
    nodes = [dict(name=name, mesh=0, skin=0), dict(name='Figure', children=[])]
    for bone, m in zip(BONES, binds):
        nodes[1]['children'].append(len(nodes))
        nodes.append(dict(name=bone, matrix=m.T.ravel().tolist()))
    mesh = dict(name=name, primitives=[dict(attributes=attributes, indices=index)])
    if shapes:
        mesh['primitives'][0]['targets'] = targets
        mesh['weights'] = [0] * len(shapes)
        mesh['extras'] = dict(targetNames=shapes)
    file = dict(
        asset=dict(version='2.0', generator='Bolzplatz 27, blender/players',
                   copyright='Bolzplatz 27 contributors, CC BY-SA 4.0'),
        scene=0, scenes=[dict(nodes=[0, 1])], nodes=nodes,
        skins=[dict(joints=list(range(2, 2 + len(BONES))), skeleton=1,
                    inverseBindMatrices=add(inverse.reshape(-1, 16), 'MAT4', FLOAT))],
        meshes=[mesh],
        accessors=accessors, bufferViews=views, buffers=[dict(byteLength=len(blob))])
    text = json.dumps(file, separators=(',', ':')).encode()
    text += b' ' * (-len(text) % 4)
    blob += b'\0' * (-len(blob) % 4)
    with open(path, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(text) + len(blob)))
        f.write(struct.pack('<I4s', len(text), b'JSON') + text)
        f.write(struct.pack('<I4s', len(blob), b'BIN\0') + blob)
    return len(blob)
