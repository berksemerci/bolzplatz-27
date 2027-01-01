# SPDX-License-Identifier: GPL-2.0-or-later
"""The two faces of the family: how heavy their strokes are and how high their
letters stand, in thousandths of an em. Both are drawn by the same functions.
"""

import copy


class Face:
    def __init__(self, heading):
        self.heading = heading
        # Upright and level strokes of the small letters, then of the capitals.
        self.v, self.h = self.of((116, 93), (96, 79))
        self.vc, self.hc = self.of((125, 100), (101, 83))
        # A round stroke looks thinner than a straight one: it is at its full
        # width in one place only.
        self.round = self.of(1.03, 1.05)
        self.cap, self.x = self.of((710, 524), (710, 534))
        self.up, self.down = self.of((742, -186), (745, -196))
        # How far rounds reach over the lines, to look as high as flat letters.
        self.over = self.of(10, 9)
        # Handles of the rounds, level and upright: the squarishness.
        self.level, self.upright = self.of((0.64, 0.64), (0.625, 0.63))
        self.dot = self.of(128, 116)

    def of(self, heading, text):
        """Picks the measure of the face at hand."""
        return heading if self.heading else text

    def small(self, scale, weight=1.0):
        """The face to draw a letter with that will be shrunk to `scale`, so
        that its strokes keep `weight` of their width."""
        face = copy.copy(self)
        by = weight / scale
        for name in ("v", "h", "vc", "hc", "dot"):
            setattr(face, name, getattr(self, name) * by)
        return face


FACES = {"bolzplatz_heading.ttf": Face(True), "bolzplatz_text.ttf": Face(False)}
