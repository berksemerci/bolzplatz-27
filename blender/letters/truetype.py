# SPDX-License-Identifier: GPL-2.0-or-later
"""Writes a TrueType font, table by table: no library for it comes with
Blender, and the format is small once nothing but plain outlines, kerning and
one swap of signs is wanted.
"""

import math
import struct

# Seconds since 1904, as the format counts. A fixed day, so that the same
# letters always give the same file.
MADE = 3881606400


def _table_checksum(data):
    data += b"\0" * (-len(data) % 4)
    return sum(struct.unpack(">%dI" % (len(data) // 4), data)) & 0xFFFFFFFF


def _points(shape, scale):
    """Contours as whole-numbered points with their flag "on the curve"."""
    contours = []
    for contour in shape.contours:
        points = []
        for a, c, _ in contour:
            points.append((round(a.real * scale), round(a.imag * scale), True))
            if c is not None:
                points.append((round(c.real * scale), round(c.imag * scale), False))
        # Two points in one place are nothing but trouble for a renderer.
        points = [p for k, p in enumerate(points) if p[:2] != points[k - 1][:2] or not p[2]]
        if len(points) > 2:
            contours.append(points)
    return contours


def _extent(contours):
    """The box around the curves themselves, not around their handles."""
    across, up = [], []
    for contour in contours:
        for k, (x, y, on) in enumerate(contour):
            if on:
                across.append(x)
                up.append(y)
                continue
            before, after = contour[k - 1], contour[(k + 1) % len(contour)]
            for values, a, c, b in ((across, before[0], x, after[0]), (up, before[1], y, after[1])):
                if min(a, b) <= c <= max(a, b):
                    continue
                t = (a - c) / (a - 2.0 * c + b)
                values.append(a * (1.0 - t) ** 2 + 2.0 * c * t * (1.0 - t) + b * t * t)
    return math.floor(min(across)), math.floor(min(up)), math.ceil(max(across)), math.ceil(max(up))


def _glyph(contours):
    if not contours:
        return b"", (0, 0, 0, 0)
    points = [p for contour in contours for p in contour]
    bounds = _extent(contours)
    data = struct.pack(">hhhhh", len(contours), *bounds)
    last = -1
    for contour in contours:
        last += len(contour)
        data += struct.pack(">H", last)
    data += struct.pack(">H", 0)
    flags, across, up = b"", b"", b""
    x = y = 0
    for px, py, on in points:
        flag = 1 if on else 0
        for step, short, same, where in ((px - x, 2, 16, "x"), (py - y, 4, 32, "y")):
            if step == 0:
                flag |= same
                part = b""
            elif abs(step) < 256:
                flag |= short | (same if step > 0 else 0)
                part = bytes([abs(step)])
            else:
                part = struct.pack(">h", step)
            if where == "x":
                across += part
            else:
                up += part
        flags += bytes([flag])
        x, y = px, py
    data += flags + across + up
    return data + b"\0" * (-len(data) % 4), bounds


def _character_map(characters):
    """Format 4: runs of characters whose glyphs follow one another."""
    runs = []
    for code in sorted(characters):
        glyph = characters[code]
        if runs and code == runs[-1][1] + 1 and glyph - code == runs[-1][2]:
            runs[-1][1] = code
        else:
            runs.append([code, code, glyph - code])
    runs.append([0xFFFF, 0xFFFF, 1])
    count = len(runs)
    power = 1
    while power * 2 <= count:
        power *= 2
    body = struct.pack(">HHHH", count * 2, power * 2, power.bit_length() - 1, (count - power) * 2)
    body += struct.pack(">%dH" % count, *[r[1] for r in runs]) + b"\0\0"
    body += struct.pack(">%dH" % count, *[r[0] for r in runs])
    body += struct.pack(">%dH" % count, *[r[2] & 0xFFFF for r in runs])
    body += struct.pack(">%dH" % count, *[0] * count)
    part = struct.pack(">HHH", 4, len(body) + 6, 0) + body
    return struct.pack(">HHHHIHHI", 0, 2, 0, 3, 20, 3, 1, 20) + part


def _names(texts):
    records, strings = [], b""
    for number in sorted(texts):
        text = texts[number].encode("utf-16-be")
        records.append(struct.pack(">HHHHHH", 3, 1, 0x409, number, len(text), len(strings)))
        strings += text
    return struct.pack(">HHH", 0, len(records), 6 + 12 * len(records)) + b"".join(records) + strings


def _coverage(glyphs):
    glyphs = sorted(glyphs)
    return struct.pack(">HH", 1, len(glyphs)) + struct.pack(">%dH" % len(glyphs), *glyphs)


def _classes(members):
    """Format 2 of a class definition; `members` is the class of each glyph."""
    runs = []
    for glyph in sorted(members):
        if runs and glyph == runs[-1][1] + 1 and members[glyph] == runs[-1][2]:
            runs[-1][1] = glyph
        else:
            runs.append([glyph, glyph, members[glyph]])
    return struct.pack(">HH", 2, len(runs)) + b"".join(struct.pack(">HHH", *r) for r in runs)


def _joined(head, parts):
    """A head followed by offsets to the parts, and the parts themselves."""
    place = len(head) + 2 * len(parts)
    offsets, body = b"", b""
    for part in parts:
        part += b"\0" * (len(part) % 2)
        offsets += struct.pack(">H", place + len(body))
        body += part
    return head + offsets + body


def _layout(feature, lookups, used):
    """The frame that GPOS and GSUB share: one feature for every script.
    `used` are the lookups the feature asks for, the others serve those."""
    language = struct.pack(">HHHH", 0, 0xFFFF, 1, 0)
    script = struct.pack(">HH", 4, 0) + language
    scripts = struct.pack(">H", 2)
    place = 2 + 6 * 2
    for tag in (b"DFLT", b"latn"):
        scripts += tag + struct.pack(">H", place)
        place += len(script)
    scripts += script * 2
    features = struct.pack(">H", 1) + feature + struct.pack(">H", 8)
    features += struct.pack(">HH", 0, len(used)) + struct.pack(">%dH" % len(used), *used)
    table = _joined(struct.pack(">H", len(lookups)), lookups)
    head = struct.pack(">HHHHH", 1, 0, 10, 10 + len(scripts), 10 + len(scripts) + len(features))
    return head + scripts + features + table


def _kerning(first, second, values):
    """Pairs by class. `first` and `second` give the class of glyphs, from 1;
    `values` the change of distance for a pair of classes."""
    rows, columns = max(first.values()) + 1, max(second.values()) + 1
    records = b"".join(struct.pack(">h", values.get((i, j), 0)) for i in range(rows) for j in range(columns))
    parts = [_coverage(first), _classes(first), _classes(second)]
    place = 16 + len(records)
    offsets = []
    for part in parts:
        offsets.append(place)
        place += len(part)
    pairs = struct.pack(">HHHHHHHH", 2, offsets[0], 4, 0, offsets[1], offsets[2], rows, columns)
    pairs += records + b"".join(parts)
    return _layout(b"kern", [_joined(struct.pack(">HHH", 2, 0, 1), [pairs])], [0])


def _swap_between(around, swaps):
    """Swaps glyphs that stand between two of `around`."""
    befores = sorted(swaps)
    single = struct.pack(">HHH", 2, 6 + 2 * len(befores), len(befores))
    single += struct.pack(">%dH" % len(befores), *[swaps[g] for g in befores]) + _coverage(befores)
    near, middle = _coverage(around), _coverage(befores)
    # Format 3 of a chain: a glyph before, the glyph itself, a glyph after.
    size = 2 + 4 + 4 + 4 + 2 + 4
    chain = struct.pack(">H", 3)
    chain += struct.pack(">HH", 1, size) + struct.pack(">HH", 1, size + len(near))
    chain += struct.pack(">HH", 1, size) + struct.pack(">HHH", 1, 0, 1)
    chain += near + middle
    lookups = [_joined(struct.pack(">HHH", 6, 0, 1), [chain]), _joined(struct.pack(">HHH", 1, 0, 1), [single])]
    return _layout(b"calt", lookups, [0])


def font(glyphs, characters, kerning, swaps, about):
    """The bytes of a font file.

    `glyphs`      list of (name, shape or None, advance) in thousandths; the
                  first is the box for what is missing
    `characters`  which glyph a character shows
    `kerning`     (first classes, second classes, values) in thousandths
    `swaps`       (glyphs around, {glyph: the glyph to show instead})
    `about`       names, weight and the heights of the face
    """
    units = about["units"]
    scale = units / 1000.0

    def whole(value):
        return int(round(value * scale))

    places, outlines, metrics, boxes = [0], b"", [], []
    most_points = most_contours = 0
    for _, shape, advance in glyphs:
        contours = _points(shape, scale) if shape is not None else []
        data, bounds = _glyph(contours)
        outlines += data
        places.append(len(outlines))
        metrics.append((whole(advance), bounds[0]))
        if contours:
            boxes.append((bounds, whole(advance)))
        most_points = max(most_points, sum(len(c) for c in contours))
        most_contours = max(most_contours, len(contours))
    left, low = min(b[0][0] for b in boxes), min(b[0][1] for b in boxes)
    right, high = max(b[0][2] for b in boxes), max(b[0][3] for b in boxes)
    up, down = whole(about["ascent"]), whole(about["descent"])

    tables = {}
    tables[b"head"] = struct.pack(">IIIIHHQQhhhhHHhhh", 0x00010000, about["revision"], 0, 0x5F0F3CF5, 0x000B, units,
                                  MADE, MADE, left, low, right, high, 0, 8, 2, 1, 0)
    tables[b"hhea"] = struct.pack(">IhhhHhhhhhhhhhhhH", 0x00010000, up, -down, 0, max(m[0] for m in metrics),
                                  min(m[1] for m in metrics), min(a - b[2] for b, a in boxes),
                                  right, 1, 0, 0, 0, 0, 0, 0, 0, len(metrics))
    tables[b"maxp"] = struct.pack(">IHHHHHHHHHHHHHH", 0x00010000, len(glyphs), most_points, most_contours,
                                  0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0)
    tables[b"hmtx"] = b"".join(struct.pack(">Hh", *m) for m in metrics)
    tables[b"cmap"] = _character_map(characters)
    tables[b"loca"] = struct.pack(">%dI" % len(places), *places)
    tables[b"glyf"] = outlines
    tables[b"name"] = _names(about["names"])
    tables[b"post"] = struct.pack(">IIhhIIIII", 0x00030000, 0, whole(about["underline"][0]),
                                  whole(about["underline"][1]), 0, 0, 0, 0, 0)
    tables[b"GPOS"] = _kerning(kerning[0], kerning[1], {k: whole(v) for k, v in kerning[2].items()})
    tables[b"GSUB"] = _swap_between(*swaps)
    advances = [m[0] for m in metrics if m[0]]
    os2 = struct.pack(">HhHHH", 4, sum(advances) // len(advances), about["weight"], about["width"], 0)
    os2 += struct.pack(">hhhhhhhhhh", *[whole(v) for v in (650, 600, 0, 75, 650, 600, 0, 350, 70, 300)])
    os2 += struct.pack(">h", 0) + bytes([2, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    # Latin with its extensions and punctuation; money, letterlike signs,
    # arrows, sums, shapes and dingbats.
    ranges = sum(1 << bit for bit in (0, 1, 2, 31))
    more = sum(1 << (bit - 32) for bit in (33, 35, 37, 38, 45, 47))
    os2 += struct.pack(">IIII", ranges, more, 0, 0) + b"B27 "
    os2 += struct.pack(">HHH", 0x0040 | 0x0080, min(characters), min(max(characters), 0xFFFF))
    os2 += struct.pack(">hhhHH", up, -down, 0, max(up, high), max(down, -low))
    os2 += struct.pack(">II", 1 | (1 << 1) | (1 << 4) | (1 << 7), 0)
    os2 += struct.pack(">hhHHH", whole(about["x_height"]), whole(about["cap_height"]), 0, 32, 2)
    tables[b"OS/2"] = os2

    count = len(tables)
    power = 1
    while power * 2 <= count:
        power *= 2
    head = struct.pack(">IHHHH", 0x00010000, count, power * 16, power.bit_length() - 1, (count - power) * 16)
    place = len(head) + 16 * count
    body, where = b"", 0
    for tag in sorted(tables):
        data = tables[tag]
        head += struct.pack(">4sIII", tag, _table_checksum(data), place + len(body), len(data))
        if tag == b"head":
            where = place + len(body)
        body += data + b"\0" * (-len(data) % 4)
    whole_file = head + body
    balance = (0xB1B0AFBA - _table_checksum(whole_file)) & 0xFFFFFFFF
    return whole_file[:where + 8] + struct.pack(">I", balance) + whole_file[where + 12:]
