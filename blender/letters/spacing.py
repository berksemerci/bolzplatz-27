# SPDX-License-Identifier: GPL-2.0-or-later
"""The room between letters: what each has at its sides, and the pairs that
have to stand closer or further apart than that.
"""

import numpy as np

# The side of a letter in one sign: s a stem, r a round, d a diagonal or an
# open side, and steps between them.
SIDES = {
    "a": "es", "b": "sr", "c": "ro", "d": "rs", "e": "re", "f": "tt", "g": "rs", "h": "sn", "i": "ss", "j": "ss",
    "k": "sd", "l": "st", "m": "sn", "n": "sn", "o": "rr", "p": "sr", "q": "rs", "r": "st", "s": "ee", "t": "tt",
    "u": "ns", "v": "dd", "w": "dd", "x": "dd", "y": "dd", "z": "oo",
    "A": "dd", "B": "SR", "C": "Ro", "D": "SR", "E": "So", "F": "Sd", "G": "RS", "H": "SS", "I": "SS", "J": "oS",
    "K": "Sd", "L": "Sd", "M": "SS", "N": "SS", "O": "RR", "P": "So", "Q": "RR", "R": "Se", "S": "ee", "T": "dd",
    "U": "SS", "V": "dd", "W": "dd", "X": "dd", "Y": "dd", "Z": "oo",
    "ß": "sr", "ẞ": "SR", "æ": "ee", "œ": "re", "Æ": "do", "Œ": "Ro", "ø": "rr", "Ø": "RR", "đ": "rs", "ð": "rr",
    "Ð": "SR", "Đ": "SR", "þ": "sr", "Þ": "SR", "ħ": "sn", "Ħ": "SS", "ŧ": "tt", "Ŧ": "dd", "ł": "st", "Ł": "Sd",
    "ŋ": "ss", "Ŋ": "SS", "ĸ": "sd", "ſ": "td", "ŀ": "so", "Ŀ": "Sd", "ŉ": "on", "ĳ": "ss", "Ĳ": "SS", "µ": "ss",
    "ı": "ss", "ȷ": "ss",
}
ROOM = {
    # Small stems, the softer side of an arch, small rounds, in between.
    "s": (50, 76), "n": (47, 72), "r": (36, 54), "e": (32, 48), "o": (24, 37), "t": (18, 29), "d": (10, 18),
    "S": (54, 80), "R": (38, 57),
}
# Signs have as much room on both sides as is written here.
SIGN_ROOM = {
    ".": (48, 62), ",": (48, 62), ":": (54, 72), ";": (54, 72), "!": (52, 72), "?": (30, 42), "¡": (52, 72),
    "¿": (30, 42), "'": (40, 54), '"': (40, 54), "‘": (36, 48), "’": (36, 48), "‚": (36, 48), "“": (36, 48),
    "”": (36, 48), "„": (36, 48), "(": (36, 50), ")": (36, 50), "[": (48, 64), "]": (48, 64), "{": (30, 40),
    "}": (30, 40), "/": (8, 12), "\\": (8, 12), "|": (70, 90), "¦": (70, 90), "_": (0, 0), "-": (40, 54),
    "–": (44, 54), "—": (40, 50), "―": (40, 50), "•": (60, 76), "·": (56, 78), "…": (48, 62), "‹": (34, 44),
    "›": (34, 44), "«": (34, 44), "»": (34, 44), "&": (30, 40), "@": (40, 54), "#": (24, 32), "%": (34, 46),
    "*": (30, 40), "°": (30, 40), "^": (30, 40), "§": (40, 52), "¶": (40, 56), "©": (40, 52), "®": (40, 52),
    "™": (30, 40), "№": (48, 64), "ª": (30, 40), "º": (30, 40), "¹": (30, 38), "²": (30, 38), "³": (30, 38),
    "½": (34, 44), "¼": (34, 44), "¾": (34, 44), "¢": (36, 48), "¤": (30, 40), "†": (30, 40), "‡": (30, 40),
}
# These stand in tables and sums, so they are as wide as a figure.
AS_WIDE_AS_A_FIGURE = "+−×÷=≠±<>≤≥~≈¬€£¥$"

STEP = 20
LEVELS = np.arange(-210, 950, STEP) + 7.0


def room(f, letter):
    """Left and right of a letter."""
    sides = SIDES[letter]
    return f.of(*ROOM[sides[0]]), f.of(*ROOM[sides[1]])


def _profile(shape, advance):
    """How far the ink stays away from both edges, level by level."""
    left, right = np.full(len(LEVELS), 1000.0), np.full(len(LEVELS), 1000.0)
    for k, level in enumerate(LEVELS):
        span = shape.span(level)
        if span:
            left[k], right[k] = span[0], advance - span[1]
    return left, right


def _nearest(values):
    """The least within two levels: shapes come close at a slant as well."""
    wide = np.pad(values, 2, constant_values=1000.0)
    return np.min([wide[k:k + len(values)] for k in range(5)], axis=0)


def kerning(f, glyphs, tall, points):
    """Values for every pair of `glyphs` (name: shape and advance), from the
    white between them. `tall` are the names that reach the height of the
    capitals, `points` those of points, dashes and quotes."""
    names = list(glyphs)
    profiles = [_profile(*glyphs[name]) for name in names]
    left = np.array([p[0] for p in profiles])
    right = np.array([p[1] for p in profiles])
    near_left = np.array([_nearest(p[0]) for p in profiles])
    near_right = np.array([_nearest(p[1]) for p in profiles])
    # White further in than this is not seen as part of the gap.
    deep, deep_point = f.of(216, 270), f.of(244, 296)
    low = (LEVELS > 0) & (LEVELS < f.x)
    high = (LEVELS > 0) & (LEVELS < f.cap)
    is_point = np.array([name in points for name in names])
    is_tall = np.array([name in tall for name in names])
    # Pairs with more white than this stand apart from the rest of a word.
    wanted, wanted_tall, least = f.of(154, 216), f.of(162, 226), f.of(56, 84)
    result = {}
    for i, one in enumerate(names):
        gap = right[i][None, :] + left
        white = np.minimum(gap, deep)
        by_level = np.where((is_tall & is_tall[i])[:, None], np.where(high, white, np.nan),
                            np.where(low, white, np.nan))
        average = np.nanmean(by_level, axis=1)
        limit = np.where(is_tall & is_tall[i], wanted_tall, wanted)
        # A point has ink on a few levels only, and only those count; where the
        # letter next to it ends below or above them, it keeps its place.
        for j in np.flatnonzero(is_point | is_point[i]):
            inked = (left[j] < 900.0) & (near_right[i] < 900.0) if is_point[j] \
                else (near_left[j] < 900.0) & (right[i] < 900.0)
            enough = (gap[j] < 900.0).sum() >= 3
            average[j] = np.minimum(gap[j], deep_point)[inked].mean() if enough else limit[j]
        closest = (right[i][None, :] + near_left).min(axis=1)
        change = np.minimum((limit - average) * f.of(0.95, 0.92), 0.0)
        change = np.maximum(change, np.minimum(least - closest, 0.0))
        change = np.maximum(change, f.of(-76, -80))
        tight = f.of(26, 36)
        change = np.where(closest < tight, tight - closest, change)
        for j in range(len(names)):
            value = int(round(change[j] / 4.0) * 4)
            if value <= -12 or value >= 8:
                result[one, names[j]] = value
    return result


def _alike(rows):
    """Puts rows that hardly differ into one class, known by its first row."""
    chosen, members = [], []
    for row in rows:
        for number, other in enumerate(chosen):
            if np.abs(row - other).max() <= 8:
                members.append(number)
                break
        else:
            members.append(len(chosen))
            chosen.append(row)
    return np.array(chosen), members


def by_class(numbers, pairs):
    """Puts glyphs that behave alike into classes, or the table would be larger
    than all the letters. `numbers` are the glyph numbers of the names."""
    firsts = sorted({a for a, _ in pairs}, key=numbers.get)
    seconds = sorted({b for _, b in pairs}, key=numbers.get)
    table = np.array([[pairs.get((a, b), 0) for b in seconds] for a in firsts])
    table, rows = _alike(table)
    table, columns = _alike(table.T)
    first = {numbers[a]: row + 1 for a, row in zip(firsts, rows)}
    second = {numbers[b]: column + 1 for b, column in zip(seconds, columns)}
    values = {(i + 1, j + 1): int(table[j, i]) for j, i in np.argwhere(table)}
    return first, second, values
