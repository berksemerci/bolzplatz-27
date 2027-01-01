# SPDX-License-Identifier: GPL-2.0-or-later
"""Accents, and the letters that carry one.

An accent is drawn around x = 0 and stands on y = 0 when it belongs above a
letter; one that belongs below hangs from y = 0. Each is an object with two
forms: over capitals there is less room, so those are flatter.
"""

from outline import Path, box, oval, polygon, stroke
from small_letters import dot


def grave(f, flat):
    return acute(f, flat).mirror(0)


def acute(f, flat):
    top = f.of(126, 128) * (0.9 if flat else 1.0)
    return polygon((-f.of(66, 56), 0), (-f.of(8, 2), top), (f.of(112, 102), top), (f.of(28, 22), 0))


def circumflex(f, flat):
    w, top = f.of(134, 128), f.of(118, 122) * (0.92 if flat else 1.0)
    foot, peak = f.of(100, 84), f.of(50, 42)
    return polygon((-w, 0), (-peak, top), (peak, top), (w, 0), (w - foot, 0), (0, top * f.of(0.50, 0.54)),
                   (foot - w, 0))


def caron(f, flat):
    return circumflex(f, flat).flip(f.of(118, 122) * (0.92 if flat else 1.0))


def dieresis(f, flat):
    size, apart = f.of(110, 100), 152
    return dot(f, -apart / 2.0 - size / 2.0, 0, size) + dot(f, apart / 2.0 - size / 2.0, 0, size)


def tilde(f, flat):
    w, rise, thick = 112, f.of(22, 26), f.h * f.of(0.86, 0.90)
    middle = f.of(58, 60)
    return stroke([(-w, middle - rise * 1.5), (-w * 0.84, middle + rise * 1.5), (-w * 0.42, middle + rise * 1.3),
                   (0, middle), (w * 0.42, middle - rise * 1.3), (w * 0.84, middle - rise * 1.5),
                   (w, middle + rise * 1.5)], thick, thick)


def macron(f, flat):
    return box(-f.of(118, 114), 14, f.of(118, 114), 14 + f.h * f.of(0.84, 0.90))


def breve(f, flat):
    w, top, side, h = f.of(126, 120), f.of(112, 114) * (0.94 if flat else 1.0), f.of(84, 72), f.h * 0.86
    path = Path().move(-w, top).rise(0, 0, f.upright, f.level).fall(w, top, f.level, f.upright).line(w - side, top)
    return path.rise(0, h, 0.6, 0.6).fall(side - w, top, 0.6, 0.6).close().shape()


def ring(f, flat):
    size, side, h = f.of(178, 170), f.of(56, 50), f.of(50, 46)
    return oval(-size / 2.0, 0, size / 2.0, size * 0.94, 0, 0.58, 0.58) \
        - oval(side - size / 2.0, h, size / 2.0 - side, size * 0.94 - h, 0, 0.56, 0.56)


def double_acute(f, flat):
    top, w, lean, apart = f.of(126, 128) * (0.9 if flat else 1.0), f.of(86, 72), 50, f.of(124, 118)
    one = polygon((0, 0), (lean, top), (lean + w + 12, top), (w, 0))
    middle = (apart + lean + w + 12) / 2.0
    return one.move(-middle) + one.move(apart - middle)


def dot_above(f, flat):
    return dot(f, -f.dot / 2.0, 0)


def cedilla(f, flat):
    side, h = f.v * f.of(0.64, 0.74), f.h * f.of(0.66, 0.74)
    left, right, top, low = -side * 0.52, f.of(96, 92), f.of(-34, -38), f.of(-198, -204)
    middle, flat_end = (top + low) / 2.0, 22
    path = Path().move(left, 8).line(left + side, 8).line(left + side, top)
    path.fall(right, middle + 6, f.level, f.upright).line(right, middle - 6).rise(flat_end, low, f.upright, f.level)
    path.line(-f.of(96, 92), low).line(-f.of(96, 92), low + h).line(flat_end, low + h)
    path.fall(right - side * 1.08, middle, 0.6, 0.6).rise(flat_end, top - h, 0.6, 0.6).line(left, top - h)
    return path.close().shape()


def ogonek(f, flat):
    """Hangs from the foot of a stem whose right edge is at x = 0."""
    side, h = f.v * f.of(0.66, 0.76), f.h * f.of(0.66, 0.74)
    low, left = f.of(-196, -202), -f.of(112, 104)
    path = Path().move(-side * 1.02, 8).curve(-side * 1.1, -46, left, -62, left, f.of(-124, -126))
    path.rise(-f.of(28, 24), low, 0.6, 0.6).line(14, low).line(14, low + h)
    path.line(f.of(-14, -8), low + h).fall(left + side, f.of(-110, -116), 0.6, 0.6)
    return path.curve(left + side, -66, 0, -48, 0, 8).close().shape()


def comma_below(f, flat):
    size = f.of(104, 96)
    return polygon((-size * 0.44, -f.of(52, 54)), (size * 0.56, -f.of(52, 54)), (size * 0.56, -f.of(112, 110)),
                   (size * 0.14, -f.of(206, 204)), (-size * 0.38, -f.of(206, 204)), (-size * 0.10, -f.of(138, 134)),
                   (-size * 0.44, -f.of(138, 134)))


def comma_above(f, flat):
    """The sign of a g, whose own foot is in the way below."""
    return comma_below(f, flat).turn(0, 0).move(0, -f.of(52, 54))


def side_caron(f):
    """Beside d, t, l and L there is no room above: the sign is a tick."""
    w, top, low = f.of(92, 82), f.up, f.up - f.of(190, 196)
    return polygon((0, top - f.of(70, 74)), (0, top), (w, top), (w, top - f.of(70, 74)), (w * 0.52, low), (0, low))


ABOVE = {"grave": grave, "acute": acute, "circumflex": circumflex, "caron": caron, "dieresis": dieresis,
         "tilde": tilde, "macron": macron, "breve": breve, "ring": ring, "double_acute": double_acute,
         "dot": dot_above, "comma_above": comma_above}

# Which accent each letter wears. `ı` and `ȷ` lose their dot under an accent.
WORN = {
    "grave": "ÀA ÈE ÌI ÒO ÙU àa èe ìı òo ùu ẀW ẁw ỲY ỳy ǸN ǹn",
    "acute": "ÁA ÉE ÍI ÓO ÚU ÝY áa ée íı óo úu ýy ĆC ćc ĹL ĺl ŃN ńn ŔR ŕr ŚS śs ŹZ źz ẂW ẃw ǾØ ǿø ǼÆ ǽæ",
    "circumflex": "ÂA ÊE ÎI ÔO ÛU âa êe îı ôo ûu ĈC ĉc ĜG ĝg ĤH ĥh ĴJ ĵȷ ŜS ŝs ŴW ŵw ŶY ŷy",
    "caron": "ČC čc ĎD ĚE ěe ŇN ňn ŘR řr ŠS šs ŤT ŽZ žz ǍA ǎa ǏI ǐı ǑO ǒo ǓU ǔu ǦG ǧg",
    "dieresis": "ÄA ËE ÏI ÖO ÜU äa ëe ïı öo üu ÿy ŸY ẄW ẅw",
    "tilde": "ÃA ÑN ÕO ãa ñn õo ĨI ĩı ŨU ũu ẼE ẽe",
    "macron": "ĀA āa ĒE ēe ĪI īı ŌO ōo ŪU ūu",
    "breve": "ĂA ăa ĔE ĕe ĞG ğg ĬI ĭı ŎO ŏo ŬU ŭu",
    "ring": "ÅA åa ŮU ůu",
    "double_acute": "ŐO őo ŰU űu",
    "dot": "ĊC ċc ĖE ėe ĠG ġg İI ŻZ żz ẆW",
    "comma_above": "ģg",
}
BELOW = {
    "cedilla": "ÇC çc ŞS şs ŢT ţt",
    "comma_below": "ĢG ĶK ķk ĻL ļl ŅN ņn ŖR ŗr ȘS șs ȚT țt",
}
