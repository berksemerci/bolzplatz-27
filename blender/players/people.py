# SPDX-License-Identifier: GPL-2.0-or-later
"""The five people whose heads the players wear. They are made up; nobody real
is meant. Skin tone and hair colour are not part of a person here, the game
picks them; the tones below are only for pictures made in Blender.

woman        1 for a woman's features
width        how wide the face is at some heights: [(height, factor), ...]
chin_up      how far the chin is drawn up, in metres
nose         (thickness, width of the wings, tip up, tip forward)
lips         how full; mouth: how wide; smile: how far its corners go up
philtrum     depth of the groove under the nose
eye_open     how far the eyes are open; eye_tilt: how high the outer corner is
brow_ridge, cheekbone, cheek, jaw
             how strong each of them is
neck         radius at the top and at the bottom
throat       size of the Adam's apple; ear: size of the ears
brows        (up, more arch, thickness, how dense)
lashes       length; stubble: how dark a shaved beard shows; beard: 1 or 0
blush, lipstick, freckles
             how strong the colour is
"""

MAN = dict(
    woman=0, tone=0xdba488, hair=0x4a3022, width=[(0, 1)], chin_up=0, nose=(1, 1, 0, 0), lips=1,
    mouth=1, smile=.0004, philtrum=1, eye_open=1, eye_tilt=.0013, brow_ridge=1, cheekbone=1,
    cheek=1, jaw=1, neck=(.0500, .0560), throat=1, ear=1, brows=(0, 0, 1, 1), lashes=1,
    stubble=.55, beard=0, blush=.70, lipstick=0, freckles=.35)

WOMAN = dict(
    MAN, woman=1, width=[(.055, .985), (.020, .975), (-.012, .965), (-.030, .950), (-.045, .930),
                         (-.058, .918), (-.075, .905), (-.092, .88), (-.105, .86)],
    chin_up=.0045, nose=(.84, .84, .0016, -.0010), lips=1.26, mouth=.95, smile=.0009, philtrum=.55,
    eye_open=1.15, eye_tilt=.0021, brow_ridge=.25, cheekbone=.85, cheek=1.15, jaw=.1,
    neck=(.0420, .0475), throat=0, ear=.90, brows=(.0016, .0010, .62, .8), lashes=1.4, stubble=0,
    blush=.62, lipstick=.35)

PEOPLE = [
    dict(MAN),
    dict(WOMAN, tone=0xe6b499, hair=0x7a4825, freckles=.8),
    dict(MAN, tone=0x8a563b, hair=0x17100c,
         width=[(0, 1), (-.045, 1.02), (-.075, 1.045), (-.105, 1.03)],
         nose=(1.10, 1.24, .0004, -.0012), lips=1.28, mouth=1.05, philtrum=.6, smile=.0006,
         eye_open=1.02, brows=(.0002, .0002, 1.12, 1.1), stubble=0, beard=1, blush=.30,
         freckles=.1),
    dict(WOMAN, tone=0xf0c8b0, hair=0xdda768,
         width=[(.055, .985), (.020, .980), (-.012, .980), (-.030, .972), (-.045, .955),
                (-.058, .938), (-.075, .915), (-.092, .87), (-.105, .85)],
         chin_up=.0055, nose=(.80, .82, .0022, -.0018), lips=1.20, mouth=.97, smile=.0012,
         eye_open=1.18, brows=(.0018, .0006, .66, .8), blush=.70, freckles=.2),
    dict(MAN, tone=0xc9936f, hair=0x2b1c12,
         width=[(0, 1), (-.030, .985), (-.058, .965), (-.092, .955)], chin_up=.0015,
         nose=(.96, .98, .0004, .0006), lips=1.10, mouth=.99, philtrum=.8, smile=.0007,
         eye_open=1.05, eye_tilt=.0017, brow_ridge=.9, brows=(0, 0, 1.12, 1.15), stubble=.30,
         blush=.55, freckles=.15),
]
