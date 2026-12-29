# SPDX-License-Identifier: GPL-2.0-or-later
"""How people sit and stand while they watch, and what they do when something
happens. `write` makes two files:

poses.exr   for every moment (a row, the first at the top) the turn and the
            place of all bones: two pixels each, a quaternion and a move. The
            left half is for adults, the right one for children.
poses.json  which rows belong to what they do. Everything starts and ends in
            the way they sit or stand when nothing is on: `attack` rows lead
            into it, `loop` rows can go on for as long as wanted, `release`
            rows lead out of it.
"""
import json
import os

import bpy
import numpy as np

import frame as K
from fields import smoothstep

## Rows for each second.
RATE = 12.5
TWO = ('hands', 'elbows', 'palms', 'fingers', 'feet', 'knees')


def mirrored(p):
    """The same pose with left and right changed over."""
    q = dict(p)
    for key in TWO:
        a = np.array(p[key], float)
        q[key] = a[::-1] * [-1, 1, 1]
    for key in ('toes', 'heels', 'shrug'):
        q[key] = np.array(p[key], float)[::-1]
    for key in ('spine', 'head'):
        q[key] = np.array(p[key], float) * [1, -1, -1]
    q['pelvis'] = np.array(p['pelvis'], float) * [-1, 1, 1]
    q['turn'], q['tilt'] = -p['turn'], -p['tilt']
    return q


class Person:
    """Poses of one figure. Lengths are those of an adult; a child's are
    shorter, but the seat is the same."""

    def __init__(self, figure):
        self.f = figure
        self.k = figure.arm / K.ADULT.arm
        self.hip = K.SEAT + .095 * (self.k + .06 * (self.k < 1))

    def full(self, space='chest', **p):
        """All that a pose is made of, with the hands in the world."""
        q = dict(lean=0.0, turn=0.0, tilt=0.0, spine=(0, 0, 0), head=(0, 0, 0), toes=(.16, .16),
                 heels=(0, 0), shrug=(0, 0), knees=[[.16, .2, 1], [-.16, .2, 1]],
                 elbows=[[.55, -.6, -1], [-.55, -.6, -1]],
                 palms=[[0, .2, 1], [0, .2, 1]], fingers=None)
        q.update(p)
        q['space'] = space
        q['wrists'] = q.pop('fingers')
        self.f.pose(q)
        hands = [self.f.last[s][2] for s in 'LR']
        now = self.f.pose(q)
        # Fingers and hands are kept as they point in the world.
        fingers = [-now['HAND_' + s][0][:, 1] for s in 'LR']
        out = {k: np.array(q[k], float) for k in ('pelvis', 'spine', 'head', 'feet', 'knees',
                                                  'elbows', 'palms', 'toes', 'heels', 'shrug')}
        out.update(lean=float(q['lean']), turn=float(q['turn']), tilt=float(q['tilt']),
                   hands=np.array(hands), fingers=np.array(fingers))
        return out

    def matrices(self, p):
        q = dict(p, space='world', wrists=p['fingers'])
        return self.f.matrices(q)

    def sit(self, **p):
        """Sitting; what is not said is as usual."""
        k, f = self.k, self.f
        reach = f.thigh * .985
        knee = -.02 + (.05 if k < 1 else 0) + reach
        ankle = max(f.ankle, self.hip - .035 - f.shin)
        q = dict(pelvis=[0, self.hip, -.02 + (.05 if k < 1 else 0)], lean=-.06, spine=(.16, 0, 0),
                 head=(-.06, 0, 0),
                 feet=[[.135 * k, ankle, knee + .01], [-.135 * k, ankle, knee + .01]],
                 space='pelvis',
                 hands=[[.125 * k, .115 * k, .235 * k], [-.125 * k, .115 * k, .235 * k]],
                 palms=[[-1, .1, .5], [1, .1, .5]], fingers=[[-.12, -.22, 1], [.12, -.22, 1]])
        if k < 1:
            q['heels'] = (.25, .25)
        q.update(p)
        return self.full(**q)

    def stand(self, z=0.0, **p):
        k, f = self.k, self.f
        q = dict(pelvis=[0, f.hip[1] - .012, z], lean=0.0, spine=(.04, 0, 0),
                 feet=[[.115 * k, f.ankle, z + .02], [-.115 * k, f.ankle, z - .01]],
                 space='pelvis',
                 hands=[[.235 * k, -.055 * k, .055 * k], [-.235 * k, -.055 * k, .055 * k]],
                 palms=[[-.3, 0, 1], [.3, 0, 1]], fingers=None)
        q.update(p)
        return self.full(**q)

    def hands(self, x, y, z, bias=0.0):
        """Both hands in mirrored places, seen from the chest or the head."""
        k = self.k
        return [[x * k, (y + bias) * k, z * k], [-x * k, (y - bias) * k, z * k]]


def mix(a, b, t, arc=0.0):
    """Between two poses. `arc` leads the hands around the body."""
    out = {}
    for key in a:
        out[key] = a[key] * (1 - t) + b[key] * t
    bow = arc * np.sin(np.pi * t)
    out['hands'] = out['hands'] + [[bow * .6, 0, bow], [-bow * .6, 0, bow]]
    return out


def ease(n):
    """`n` steps from just after 0 to 1."""
    t = (np.arange(n) + 1) / n
    return t * t * (3 - 2 * t)


def around(n):
    return np.arange(n) / n * 2 * np.pi


def clip(rest, moments, attack, release, arc=.10, first=None, last=None):
    """Into the first of `moments`, through all of them, and out again.
    `first` and `last` are poses on the way in and out."""
    def way(a, b, n, middle):
        if middle is None:
            return [mix(a, b, t, arc) for t in ease(n)]
        half = n // 2
        return [mix(a, middle, t, arc * .5) for t in ease(half)] \
            + [mix(middle, b, t, arc * .5) for t in ease(n - half)]

    into = way(rest, moments[0], attack, first)[:-1]
    out = way(moments[0], rest, release, last)
    return into, moments, out


def sitting(m):
    """Everything somebody does on a seat: name -> (attack, loop, release)."""
    f, k = m.f, m.k
    rest = [m.sit(lean=-.06 + .012 * np.sin(a), spine=(.16 + .018 * np.sin(a + .6),
                                                       .03 * np.sin(a * 2), .02 * np.sin(a)),
                  shrug=(.004 * np.sin(a), .004 * np.sin(a))) for a in around(48)]
    r = rest[0]
    found = {'rest': ([], rest, [])}

    def add(name, moments, attack=9, release=9, **more):
        found[name] = clip(r, moments, attack, release, **more)

    # Leaning on the knees, hands together.
    add('tense', [m.sit(lean=.22, spine=(.42 + .02 * np.sin(a), .03 * np.sin(a), 0),
                        head=(-.42, 0, 0), space='world',
                        hands=[[.035 * k, m.hip + .10 * k, r['feet'][0][2] + .06 * k],
                               [-.035 * k, m.hip + .085 * k, r['feet'][0][2] + .06 * k]],
                        elbows=[[.9, -.8, .1], [-.9, -.8, .1]],
                        palms=[[-.2, 1, 0], [.2, 1, 0]], fingers=[[-.75, .1, .6], [.75, .1, .6]])
                  for a in around(36)])
    add('crossed', [m.sit(lean=-.10, spine=(.14 + .015 * np.sin(a), 0, .02 * np.sin(a)),
                          space='chest',
                          hands=[[-.070 * k, .080 * k, .225 * k], [.070 * k, .045 * k, .255 * k]],
                          elbows=[[1, -.8, -.1], [-1, -.8, -.1]],
                          palms=[[0, 1, .3], [0, 1, .3]], fingers=[[-1, .15, -.35], [1, .1, -.35]])
                    for a in around(36)])
    # The chin in one hand, that elbow on the knee.
    add('chin', [m.sit(lean=.20, spine=(.40 + .015 * np.sin(a), 0, .04), head=(-.30, .06, .06),
                       space=('pelvis', 'head'),
                       hands=[[.06 * k, .13 * k, .24 * k], [-.035 * k, -.055 * k, .125 * k]],
                       elbows=[[.7, -.6, -.8], [-.35, -1, .25]],
                       palms=[[-1, .1, .5], [.7, 0, .7]],
                       fingers=[[-.5, -.25, .8], [.25, 1, .15]])
                 for a in around(36)])
    # Leaning back with the legs out.
    far = [[.15 * k, r['feet'][0][1], r['feet'][0][2] + .12 * k],
           [-.13 * k, r['feet'][1][1], r['feet'][1][2] + .15 * k]]
    add('back', [m.sit(lean=-.20, spine=(.12 + .015 * np.sin(a), 0, 0), head=(.06, 0, 0), feet=far,
                       heels=(-.25, -.3),
                       hands=[[.055 * k, .130 * k, .255 * k], [-.055 * k, .150 * k, .245 * k]],
                       palms=[[-.3, .9, .3], [.3, .9, .3]], fingers=[[-1, -.1, .4], [1, -.1, .4]])
                 for a in around(36)])

    def talk(a, laugh=0.0):
        beat = np.sin(2 * a)
        return m.sit(lean=-.02, turn=.10, spine=(.14 + .03 * np.sin(a) - laugh * .1, .28, -.10),
                     head=(.02 + .07 * np.sin(3 * a), .72, -.04 + .05 * np.sin(2 * a)),
                     space=('pelvis', 'chest'),
                     hands=[[.13 * k, .115 * k, .22 * k],
                            [(-.10 + .03 * np.sin(a)) * k, (.02 + .05 * beat) * k,
                             (.31 + .03 * np.cos(2 * a)) * k]],
                     elbows=[[.6, -.6, -1], [-.8, -1, -.2]],
                     palms=[[-1, .1, .5], [-.3, 1, .1]], fingers=[[-.12, -.22, 1], [.35, .45, 1]])
    left = [talk(a) for a in around(30)]
    add('talk_left', left)
    found['talk_right'] = tuple([mirrored(p) for p in part] for part in
                                clip(mirrored(r), left, 9, 9))

    def clapping(a, high=0.0, base=m.sit, **more):
        apart = .5 + .5 * np.cos(a)
        q = dict(spine=(.12, 0, 0), head=(-.04, 0, 0))
        q.update(more)
        return base(space='chest', hands=[[(.020 + .085 * apart) * k, (.10 + high) * k,
                                           (.30 - high * .25) * k],
                                          [-(.020 + .085 * apart) * k, (.09 + high) * k,
                                           (.30 - high * .25) * k]],
                    elbows=[[.9, -1, -.2], [-.9, -1, -.2]], palms=[[-.25, 1, 0], [.25, 1, 0]],
                    fingers=[[-.30, .65, 1], [.30, .65, 1]], **q)

    add('clap', [clapping(a) for a in np.arange(20) / 20 * 2 * np.pi * 5], 7, 8)
    # Hands around the mouth, a shout to the pitch.
    add('shout', [m.sit(lean=.10 + .05 * np.sin(a), spine=(.22 + .06 * np.sin(a), 0, 0),
                        head=(-.22, 0, 0), space='head', hands=m.hands(.075, .035, .165),
                        elbows=[[1, -.8, .2], [-1, -.8, .2]], palms=[[0, 0, -1], [0, 0, -1]],
                        fingers=[[-.30, 1, -.35], [.30, 1, -.35]]) for a in around(16)], 6, 8)
    # An arm out to show the neighbour something.
    add('point', [m.sit(lean=.06, spine=(.18, -.10, .03), head=(-.05, .10 * np.sin(a), 0),
                        space=('pelvis', 'chest'),
                        hands=[[.13 * k, .115 * k, .22 * k],
                               [-.13 * k, (.23 + .025 * np.sin(2 * a)) * k, .50 * k]],
                        elbows=[[.6, -.6, -1], [-.7, -1, 0]], palms=[[-1, .1, .5], [0, 1, 0]],
                        fingers=[[-.12, -.22, 1], [.1, .05, 1]]) for a in around(25)], 7, 8)

    # --- moved by the match ---
    z = r['feet'][0][2] - .06 * k
    up = m.stand(z)
    ready = m.sit(pelvis=[0, m.hip + .06, .08], lean=.62, spine=(.22, 0, 0), head=(-.45, 0, 0),
                  feet=up['feet'], hands=[[.17 * k, .08 * k, .32 * k], [-.17 * k, .08 * k, .32 * k]])

    def jump(a, arms):
        """Up and down once: `a` runs from 0 to a full turn."""
        high = max(0.0, np.sin(a)) * .085 * k
        low = max(0.0, -np.sin(a)) * .090 * k
        feet = up['feet'] + [0, high, 0]
        toes = .55 * max(0.0, np.sin(a))
        return m.stand(z, pelvis=[0, f.hip[1] - .02 - low + high, z - low * .3], feet=feet,
                       heels=(toes, toes), lean=.02 + low * .8, spine=(-.10 + low, 0, 0),
                       head=(-.16, 0, 0), **arms(a))

    def aloft(a):
        wave = .035 * np.sin(a + .7)
        return dict(space='chest', hands=[[.30 * k, (.735 + wave) * k, .09 * k],
                                          [-.27 * k, (.75 + wave) * k, .11 * k]],
                    elbows=[[1, -.2, .3], [-1, -.2, .3]], palms=[[-1, 0, .2], [1, 0, .2]],
                    fingers=[[.10, 1, .10], [-.10, 1, .10]])

    def fists(a):
        s = np.sin(a)
        return dict(space='chest', hands=[[.26 * k, (.60 + .13 * s) * k, .17 * k],
                                          [-.26 * k, (.60 + .13 * s) * k, .17 * k]],
                    elbows=[[1, -.8, .2], [-1, -.8, .2]], palms=[[-.6, 0, -.8], [.6, 0, -.8]],
                    fingers=[[-.10, 1, .15], [.10, 1, .15]])

    def overhead(a):
        apart = .5 + .5 * np.cos(2 * a)
        x = (.030 + .13 * apart) * k
        return dict(space='chest', hands=[[x, .66 * k, .16 * k], [-x, .66 * k, .16 * k]],
                    elbows=[[1, -.2, .2], [-1, -.2, .2]], palms=[[0, .3, -1], [0, .3, -1]],
                    fingers=[[-.12, 1, .10], [.12, 1, .10]])

    add('cheer', [jump(a, aloft) for a in around(7)], 6, 13, arc=.16, first=ready, last=ready)
    add('fists', [jump(a, fists) for a in around(7)], 6, 12, arc=.16, first=ready, last=ready)
    add('ovation', [m.stand(z, spine=(-.05, 0, 0), head=(-.10, 0, .04 * np.sin(a)),
                            tilt=.03 * np.sin(a), **overhead(a * 2)) for a in around(14)], 8, 13,
        arc=.14, first=ready, last=ready)
    # For the teams when they come out.
    add('applaud', [clapping(a, .10, lambda **q: m.stand(z, **q),
                             tilt=.02 * np.sin(a / 5)) for a in np.arange(20) / 20 * 2 * np.pi * 5],
        10, 13, first=ready, last=ready)
    # Not everybody gets up.
    add('seated', [m.sit(lean=-.02, spine=(-.02 + .06 * np.sin(a), 0, .05 * np.sin(a)),
                         head=(-.12, 0, 0), space='chest',
                         hands=[[.27 * k, (.66 + .06 * np.sin(2 * a)) * k, .16 * k],
                                [-.27 * k, (.66 - .06 * np.sin(2 * a)) * k, .16 * k]],
                         elbows=[[1, -.4, .3], [-1, -.4, .3]], palms=[[-1, 0, .3], [1, 0, .3]],
                         fingers=[[.05, 1, .15], [-.05, 1, .15]]) for a in around(14)], 6, 10,
        arc=.16)
    add('head', [m.sit(lean=-.10, spine=(.02 + .02 * np.sin(a), .05 * np.sin(a), 0),
                       head=(.10 + .04 * np.sin(a), .12 * np.sin(a), 0), space='head',
                       hands=m.hands(.118, .205, .045), elbows=[[1, -.25, .55], [-1, -.25, .55]],
                       palms=[[0, .2, -1], [0, .2, -1]], fingers=[[-.75, .75, -.30], [.75, .75, -.30]])
                 for a in around(24)], 6, 12, arc=.10)
    add('slump', [m.sit(lean=.24, spine=(.62 + .02 * np.sin(a), 0, 0), head=(.32, .10 * np.sin(a), 0),
                        space='world',
                        hands=[[(.115 + .012 * i) * j * k, m.hip + .095 * k, r['feet'][0][2] - .02 * k]
                               for i, j in ((0, 1), (1, -1))],
                        palms=[[-1, .1, .3], [1, .1, .3]], fingers=[[-.10, -.25, 1], [.10, -.25, 1]],
                        elbows=[[1, -.2, -.4], [-1, -.2, -.4]]) for a in around(24)], 9, 14)
    add('gasp', [m.sit(pelvis=[0, m.hip + (.155 + .012 * np.sin(a)) * k, .115], lean=.50,
                       spine=(.12, 0, 0), head=(-.50, 0, 0), feet=up['feet'], space='chest',
                       hands=[[.27 * k, (.05 + .02 * np.sin(a)) * k, .30 * k],
                              [-.27 * k, (.05 - .02 * np.sin(a)) * k, .30 * k]],
                       elbows=[[1, -.8, -.4], [-1, -.8, -.4]], palms=[[-.4, 1, .1], [.4, 1, .1]],
                       fingers=[[.15, .35, 1], [-.15, .35, 1]]) for a in around(10)], 5, 11, arc=.05)
    return found


def standing(m):
    """The same for those who stand by the lines."""
    f, k = m.f, m.k
    pocket = dict(hands=[[.185 * k, .035 * k, .085 * k], [-.185 * k, .035 * k, .085 * k]],
                  palms=[[-.3, .3, 1], [.3, .3, 1]], fingers=[[-.12, -1, .22], [.12, -1, .22]],
                  elbows=[[1, -.3, -1], [-1, -.3, -1]])

    def shift(a, **more):
        """The weight goes from one leg to the other."""
        s = np.sin(a)
        q = dict(pelvis=[.022 * s * k, f.hip[1] - .014 - .006 * abs(s), 0], tilt=-.035 * s,
                 spine=(.05 + .01 * np.sin(2 * a), 0, .05 * s), head=(-.02, 0, -.01 * s))
        q.update(more)
        return m.stand(**q)

    rest = [shift(a, **pocket) for a in around(60)]
    r = rest[0]
    found = {'stand': ([], rest, [])}

    def add(name, moments, attack=8, release=9, **more):
        found[name] = clip(r, moments, attack, release, **more)

    add('stand_crossed', [shift(a, space='chest', hands=[[-.070 * k, .080 * k, .225 * k],
                                                         [.070 * k, .045 * k, .255 * k]],
                                elbows=[[1, -.8, -.1], [-1, -.8, -.1]],
                                palms=[[0, 1, .3], [0, 1, .3]],
                                fingers=[[-1, .15, -.35], [1, .1, -.35]]) for a in around(48)])

    def talk(a):
        return shift(a, turn=.22, space=('pelvis', 'chest'),
                     spine=(.05 + .03 * np.sin(a), .22, 0),
                     head=(.02 + .07 * np.sin(3 * a), .66, .04 * np.sin(2 * a)),
                     hands=[pocket['hands'][0], [(-.12 + .03 * np.sin(a)) * k,
                                                 (-.02 + .05 * np.sin(2 * a)) * k, .30 * k]],
                     elbows=[[1, -.3, -1], [-.8, -1, -.2]],
                     palms=[[-.3, .3, 1], [-.3, 1, .1]], fingers=[[-.12, -1, .22], [.35, .45, 1]])
    left = [talk(a) for a in around(30)]
    add('stand_talk_left', left)
    found['stand_talk_right'] = tuple([mirrored(p) for p in part] for part in
                                      clip(mirrored(r), left, 8, 9))

    def clapping(a):
        x = (.020 + .085 * (.5 + .5 * np.cos(a))) * k
        return m.stand(space='chest', hands=[[x, .10 * k, .30 * k], [-x, .09 * k, .30 * k]],
                       elbows=[[.9, -1, -.2], [-.9, -1, -.2]], palms=[[-.25, 1, 0], [.25, 1, 0]],
                       fingers=[[-.30, .65, 1], [.30, .65, 1]])
    add('stand_clap', [clapping(a) for a in np.arange(20) / 20 * 2 * np.pi * 5], 7, 8)

    def jump(a, arms):
        high = max(0.0, np.sin(a)) * .11 * k
        low = max(0.0, -np.sin(a)) * .09 * k
        toes = .55 * max(0.0, np.sin(a))
        return m.stand(pelvis=[0, f.hip[1] - .02 - low + high, -low * .3],
                       feet=r['feet'] + [0, high, 0], heels=(toes, toes), lean=.02 + low * .8,
                       spine=(-.10 + low, 0, 0), head=(-.16, 0, 0), space='chest', **arms(a))

    def aloft(a):
        wave = .035 * np.sin(a + .7)
        return dict(hands=[[.30 * k, (.735 + wave) * k, .09 * k], [-.27 * k, (.75 + wave) * k, .11 * k]],
                    elbows=[[1, -.2, .3], [-1, -.2, .3]], palms=[[-1, 0, .2], [1, 0, .2]],
                    fingers=[[.10, 1, .10], [-.10, 1, .10]])

    def fists(a):
        s = np.sin(a)
        return dict(hands=[[.26 * k, (.60 + .13 * s) * k, .17 * k], [-.26 * k, (.60 + .13 * s) * k, .17 * k]],
                    elbows=[[1, -.8, .2], [-1, -.8, .2]], palms=[[-.6, 0, -.8], [.6, 0, -.8]],
                    fingers=[[-.10, 1, .15], [.10, 1, .15]])

    def drink(a):
        """A cup in the right hand, and now and then a sip."""
        up = smoothstep(2.6, 3.4, a) * smoothstep(5.4, 4.7, a)
        low, high = np.array([-.13, .03, .29]), np.array([-.115, .335, .205])
        return shift(a, space=('pelvis', 'chest'), head=(-.02 - .10 * up, .10 * np.sin(a), 0),
                     hands=[pocket['hands'][0], (low * (1 - up) + high * up) * k],
                     elbows=[[1, -.3, -1], [-.8, -1, -.1]],
                     palms=[[-.3, .3, 1], [0, 1, -.75 * up]],
                     fingers=[[-.12, -1, .22], [.75, .05, .75]])
    add('stand_drink', [drink(a) for a in around(60)])

    add('stand_cheer', [jump(a, aloft) for a in around(7)], 6, 10, arc=.16)
    add('stand_fists', [jump(a, fists) for a in around(7)], 6, 10, arc=.16)
    add('stand_head', [shift(a, spine=(-.02, .05 * np.sin(a), 0), head=(.12, .12 * np.sin(a), 0),
                             space='head', hands=m.hands(.118, .205, .045),
                             elbows=[[1, -.25, .55], [-1, -.25, .55]],
                             palms=[[0, .2, -1], [0, .2, -1]],
                             fingers=[[-.75, .75, -.30], [.75, .75, -.30]]) for a in around(24)],
        6, 11, arc=.10)
    add('stand_gasp', [m.stand(pelvis=[0, f.hip[1] - .07 * k, -.03], lean=.22, spine=(.12, 0, 0),
                               head=(-.24, 0, 0), space='chest',
                               hands=[[.27 * k, (.05 + .02 * np.sin(a)) * k, .30 * k],
                                      [-.27 * k, (.05 - .02 * np.sin(a)) * k, .30 * k]],
                               elbows=[[1, -.8, -.4], [-1, -.8, -.4]],
                               palms=[[-.4, 1, .1], [.4, 1, .1]],
                               fingers=[[.15, .35, 1], [-.15, .35, 1]]) for a in around(10)], 5, 9,
        arc=.05)
    return found


def selling(m):
    """What those do who sell from a tray: the left hand holds it, the right one
    a cup. They look at the stand and turn to all of it."""
    k = m.k
    tray = [.262 * k, -.062 * k, .330 * k]

    def at(a, cup, points=(.45, .05, 1), left=None, space=('chest', 'chest'), **more):
        q = dict(spine=(.02, 0, 0), space=space, hands=[left or tray, np.array(cup) * k],
                 elbows=[[1, -.5, -.8], [-1, -.7, -.5]], palms=[[0, 1, .1], [0, 1, 0]],
                 fingers=[[-.10, -.05, 1], points])
        q.update(more)
        return m.stand(**q)

    rest = [at(a, [-.205, .115 + .01 * np.sin(2 * a), .37], turn=.34 * np.sin(a),
               head=(-.06, .34 * np.sin(a + .5), 0), tilt=.02 * np.sin(a)) for a in around(75)]
    found = {'vend': ([], rest, [])}

    def add(name, moments, attack=9, release=10):
        found[name] = clip(rest[0], moments, attack, release, .04)

    # Holding a cup out to somebody, first here, then there.
    add('vend_offer', [at(a, [-.10 + .05 * np.sin(a), .235 + .015 * np.sin(3 * a), .50],
                          (.15, .10, 1), turn=.42 * np.sin(a) - .08, lean=.05,
                          head=(-.08 + .05 * np.sin(3 * a), .30 * np.sin(a), .04 * np.sin(2 * a)))
                       for a in around(50)])
    # A hand at the mouth, the cup held up high.
    add('vend_call', [at(a, [-.27, .60 + .02 * np.sin(2 * a), .20], (.55, .10, 1),
                         [.080 * k, .030 * k, .160 * k], ('head', 'chest'),
                         turn=.30 * np.sin(a), spine=(-.04, 0, 0), head=(-.14, .16 * np.sin(a), 0),
                         elbows=[[1, -.8, .2], [-1, -.5, .1]],
                         palms=[[-.1, .5, -1], [0, 1, 0]], fingers=[[-.35, 1, -.10], [.55, .10, 1]])
                      for a in around(38)])
    return found


def rows_of(m, clips, names):
    """The rows of the picture for one figure."""
    out = []
    for name in names:
        for part in clips[name]:
            for p in part:
                row = []
                for turn, move in m.matrices(p):
                    row += [K.quaternion(turn), np.r_[move, 1]]
                out.append(row)
    a = np.array(out, np.float32)
    # A quaternion and its negative turn alike, but not half way between them.
    start = 0
    for name in names:
        n = sum(len(part) for part in clips[name])
        for i in range(start, start + n):
            before = a[0, ::2] if i == start else a[i - 1, ::2]
            flip = (a[i, ::2] * before).sum(1) < 0
            a[i, ::2][flip] *= -1
        start += n
    return a


## In the order the shader knows them by.
SITTING = ['rest', 'tense', 'crossed', 'chin', 'back', 'talk_left', 'talk_right', 'clap', 'shout',
           'point', 'cheer', 'fists', 'ovation', 'seated', 'head', 'slump', 'gasp']
STANDING = ['stand', 'stand_crossed', 'stand_talk_left', 'stand_talk_right', 'stand_clap',
            'stand_cheer', 'stand_fists', 'stand_head', 'stand_gasp']
## What came later.
MORE = ['applaud', 'stand_drink', 'vend', 'vend_offer', 'vend_call']


def write(folder):
    halves, table = [], []
    for figure in K.FIGURES:
        m = Person(figure)
        clips = {**sitting(m), **standing(m), **selling(m)}
        names = SITTING + STANDING + MORE
        halves.append(rows_of(m, clips, names))
        table, start = [], 0
        for name in names:
            a, b, c = (len(part) for part in clips[name])
            table.append(dict(name=name, start=start, attack=a, loop=b, release=c))
            start += a + b + c
    a = np.concatenate(halves, 1)
    h, w = a.shape[:2]
    os.makedirs(folder, exist_ok=True)
    i = bpy.data.images.new('poses', w, h, alpha=True, float_buffer=True)
    i.colorspace_settings.name = 'Non-Color'
    i.alpha_mode = 'CHANNEL_PACKED'
    i.pixels.foreach_set(a[::-1].ravel())
    s = bpy.context.scene
    k = s.render.image_settings
    k.file_format = 'OPEN_EXR'
    k.color_mode, k.color_depth, k.exr_codec = 'RGBA', '16', 'ZIP'
    s.view_settings.view_transform = 'Raw'
    path = os.path.join(folder, 'poses.exr')
    i.save_render(path, scene=s)
    with open(os.path.join(folder, 'poses.json'), 'w', newline='\n') as f:
        json.dump(dict(rate=RATE, bones=len(K.BONES), rows=h, seat=K.SEAT,
                       necks=[f_.neck.tolist() for f_ in K.FIGURES], clips=table), f, indent=1)
        f.write('\n')
    print('   %d rows, %d KB' % (h, os.path.getsize(path) // 1024))
