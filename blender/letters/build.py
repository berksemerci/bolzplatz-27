# SPDX-License-Identifier: GPL-2.0-or-later
"""Draws the two typefaces of the game and writes them as TrueType files.

    python blender/letters/build.py [folder]

Any Python with numpy will do; the one inside Blender has it. Without a folder
the files go to `godot/art/fonts`. The same letters always give the same bytes.
"""

import os
import sys

import accents
import capitals
import digits
import more_letters
import signs
import small_letters
import spacing
import truetype
from face import FACES
from outline import box

FOLDER = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "art", "fonts")
ABOUT = {
    "bolzplatz_heading.ttf": ("Bolzplatz Heading", 700, 3),
    "bolzplatz_text.ttf": ("Bolzplatz Text", 500, 4),
}
# A line of text is 1.2 em high, and the capitals stand in the middle of it.
ASCENT, DESCENT = 940, 260
SPACES = {" ": (200, 244), "\u00a0": (200, 244), "\u2007": None, "\u2009": (100, 120), "\u202f": (100, 120),
          "\u200b": (0, 0)}

CROSSED = {"đ": "d", "ħ": "h", "Ħ": "H", "ø": "o", "Ø": "O", "ł": "l", "Ł": "L"}


class Glyphs:
    def __init__(self, f):
        self.f = f
        self.shapes, self.advances, self.letters = {}, {}, {}
        self._letters()
        self._accented()
        self._figures_and_signs()
        for space, widths in SPACES.items():
            self.shapes[space] = None
            self.advances[space] = f.of(*widths) if widths else digits.advance(f)

    def _letters(self):
        f = self.f
        drawn = {**small_letters.LETTERS, **capitals.LETTERS, **more_letters.LETTERS}
        for letter, draw in drawn.items():
            shape = draw(f)
            left, right = spacing.room(f, letter)
            # Strokes that cross a letter reach into the room beside it, and
            # so does the dot of an i, which is a little wider than its stem.
            end = drawn[CROSSED.get(letter, letter)](f).bounds()[2]
            if letter in "ijıȷ":
                end = f.v
            elif letter == "ĳ":
                end = shape.span(20)[1]
            self.letters[letter] = (shape, left, end)
            self.shapes[letter] = shape.move(left)
            self.advances[letter] = end + left + right

    def _wear(self, letter, base, sign, above):
        """Puts an accent on a letter; narrow letters get room for a wide one."""
        f = self.f
        shape, left, end = self.letters[base]
        high = f.cap if base.isupper() else f.x
        flat = base.isupper() or base in "bdhklt"
        if base in "hl":
            high = f.up
        centre = {"A": end / 2.0, "a": end * 0.50, "r": end * 0.56, "L": f.vc * 0.62, "l": f.v * 0.5, "h": end * 0.5,
                  "J": end - f.vc * 0.62, "g": end * 0.50, "G": end * 0.53, "C": end * 0.52, "c": end * 0.53,
                  "E": end * 0.51, "e": end * 0.5, "Æ": end * 0.66, "æ": end * 0.5}.get(base, end / 2.0)
        if above:
            gap = f.of(46, 54)
            if sign == "ring":
                gap = f.of(24, 30)
            if sign == "dot" and not flat:
                gap = small_letters.dot_height(f) - f.x
            if sign == "comma_above":
                gap = f.of(44, 50)
            mark = accents.ABOVE[sign](f, flat).move(centre, high + gap)
            both = shape | mark if sign == "ring" and base == "A" else shape + mark
        else:
            draw = {"cedilla": accents.cedilla, "comma_below": accents.comma_below, "ogonek": accents.ogonek}[sign]
            if base in "tl":
                centre = 128 if base == "t" else end * 0.5
            if base in "kKRrnNhH" and sign == "comma_below":
                centre = f.v * 0.5 if base == "r" else end * 0.5
            if sign == "ogonek":
                centre = {"a": end, "A": end, "E": end * 0.92, "e": end * 0.72, "I": f.vc * 0.94, "i": f.v * 0.96,
                          "U": end * 0.70, "u": end}[base]
            both = shape | draw(f, flat).move(centre, 0)
        low_end, _, high_end, _ = both.bounds()
        # An accent may reach over the sides of an i, but not into a neighbour.
        spare = f.of(20, 28)
        right = self.advances[base] - left - end
        extra_left = max(0.0, spare - (left + low_end)) if base in "iıȷIlj" else 0.0
        extra_right = max(0.0, spare - (end + right - high_end)) if base in "iıȷIlj" else 0.0
        self.shapes[letter] = both.move(left + extra_left)
        self.advances[letter] = self.advances[base] + extra_left + extra_right
        self.letters[letter] = (both, left + extra_left, end)

    def _accented(self):
        f = self.f
        for sign, pairs in accents.WORN.items():
            for pair in pairs.split():
                self._wear(pair[0], pair[1:] or {"ÿ": "y"}[pair], sign, True)
        for sign, pairs in accents.BELOW.items():
            for pair in pairs.split():
                self._wear(pair[0], pair[1], sign, False)
        for letter, base in ("ĄA", "ąa", "ĘE", "ęe", "ĮI", "įi", "ŲU", "ųu"):
            self._wear(letter, base, "ogonek", False)
        tick = accents.side_caron(f)
        for letter, base in ("ďd", "ťt", "ľl", "ĽL"):
            shape, left, end = self.letters[base]
            at = {"d": end, "t": end * 0.66, "l": f.v, "L": f.vc}[base] + f.of(26, 36)
            high = 0 if base in "dlL" else 30
            both = shape + tick.move(at, high)
            self.shapes[letter] = both.move(left)
            reach = tick.bounds()[2] + at
            self.advances[letter] = left + max(reach + f.of(16, 24), self.advances[base] - left)
            self.letters[letter] = (both, left, end)

    def _figures_and_signs(self):
        f, wide = self.f, digits.advance(self.f)
        for number, draw in enumerate(digits.FIGURES.values()):
            self._centred(str(number), draw(f), wide)
        for sign, draw in signs.SIGNS.items():
            shape = draw(f)
            if sign in spacing.AS_WIDE_AS_A_FIGURE:
                self._centred(sign, shape, wide)
                continue
            side = f.of(*spacing.SIGN_ROOM.get({"‐": "-", "‑": "-", "\u00ad": "-"}.get(sign, sign), (40, 52)))
            self._centred(sign, shape, shape.bounds()[2] - shape.bounds()[0] + 2.0 * side)
        # The accents by themselves.
        for sign, name in zip("`´¨¯¸", ("grave", "acute", "dieresis", "macron", "cedilla")):
            mark = accents.cedilla(f, False) if name == "cedilla" else accents.ABOVE[name](f, False).move(0, f.x + 50)
            self._centred(sign, mark, mark.bounds()[2] - mark.bounds()[0] + 2.0 * f.of(40, 52))
        colon = signs.colon_between_figures(f)
        self._centred("3:2", colon, self.advances[":"])

    def _centred(self, name, shape, wide):
        left, _, right, _ = shape.bounds()
        self.shapes[name] = shape.move((wide - right + left) / 2.0 - left)
        self.advances[name] = wide


def missing(f):
    """An empty box stands for what the face does not have."""
    w, t = f.of(400, 460), f.of(60, 50)
    return box(40, 0, w, f.cap) - box(40 + t, t, w - t, f.cap - t), w + 40


def build(name, f):
    glyphs = Glyphs(f)
    order = sorted(glyphs.shapes, key=lambda key: (len(key), key))
    numbers = {key: k + 1 for k, key in enumerate(order)}
    shape, advance = missing(f)
    table = [(".notdef", shape, advance)]
    table += [(key, glyphs.shapes[key], glyphs.advances[key]) for key in order]
    characters = {ord(key): numbers[key] for key in order if len(key) == 1}

    figures = set("0123456789")
    points = set(".,…‚„‘’“”'\"-‐‑–—/:;!?)(]&*™°‹›«»·")
    kerned = {key: (glyphs.shapes[key], glyphs.advances[key]) for key in order
              if glyphs.shapes[key] is not None and (key.isalpha() or key in figures or key in points)}
    tall = {key for key in kerned if key.isupper() or key in "bdfhkltßđħłþð" or key in figures or key in "/?!&"}
    pairs = spacing.kerning(f, kerned, tall, points)
    # Figures keep their places in a table, whatever stands beside them.
    allowed_after_figures = set(".,…‚„’”'\"-–—/°")
    pairs = {(a, b): v for (a, b), v in pairs.items()
             if not ((a in figures and b not in allowed_after_figures) or (b in figures and a not in points))}
    # A one has room for a broad figure around it, too much after a word.
    for space in " \u00a0":
        pairs[space, "1"] = -f.of(28, 24)
    family, weight, width = ABOUT[name]
    about = {
        "units": 2048, "revision": 0x00010000, "ascent": ASCENT, "descent": DESCENT, "x_height": f.x,
        "cap_height": f.cap, "underline": (-110, f.h * 0.8), "weight": weight, "width": width,
        "names": {
            0: "The Bolzplatz 27 project, licensed under CC BY-SA 4.0", 1: family, 2: "Regular",
            3: family + " 1.0", 4: family, 5: "Version 1.0", 6: family.replace(" ", ""), 13: "CC BY-SA 4.0",
            14: "https://creativecommons.org/licenses/by-sa/4.0/",
        },
    }
    swaps = ([numbers[key] for key in sorted(figures)], {numbers[":"]: numbers["3:2"]})
    return truetype.font(table, characters, spacing.by_class(numbers, pairs), swaps, about), glyphs, pairs


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else FOLDER
    for name, f in FACES.items():
        data, glyphs, pairs = build(name, f)
        with open(os.path.join(folder, name), "wb") as file:
            file.write(data)
        print("%s: %d bytes, %d glyphs, %d pairs" % (name, len(data), len(glyphs.shapes), len(pairs)))


if __name__ == "__main__":
    main()
