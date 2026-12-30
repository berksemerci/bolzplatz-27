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
eyes         (further apart, higher), in metres
relaxed      how far the inner ends of the brows are up, in metres
hump         a bump on the bridge of the nose; chin: how far it stands out
cleft        1 for a dimple in the chin
age          0 for a smooth face, 1 for lines on the forehead and by the nose
neck         radius at the top and at the bottom
throat       size of the Adam's apple; ear: size of the ears
brows        (up, more arch, thickness, how dense)
lashes       length; stubble: how dark a shaved beard shows; beard: 1 or 0
blush, lipstick, freckles
             how strong the colour is
"""

MAN = dict(
    woman=0, tone=0xdba488, hair=0x4a3022, width=[(0, 1)], chin_up=0, nose=(1, 1, 0, 0), lips=1,
    mouth=1, smile=.0014, philtrum=1, eye_open=1, eye_tilt=.0006, brow_ridge=.8, cheekbone=1,
    cheek=1, jaw=1, eyes=(0, 0), relaxed=.0022, hump=0, chin=0, cleft=0, age=0,
    neck=(.0500, .0560), throat=1, ear=1, brows=(.0006, 0, 1, 1), lashes=1, stubble=.3, beard=0,
    blush=.70, lipstick=0, freckles=.35)

WOMAN = dict(
    MAN, woman=1, width=[(.055, .985), (.020, .975), (-.012, .965), (-.030, .950), (-.045, .930),
                         (-.058, .918), (-.075, .905), (-.092, .88), (-.105, .86)],
    chin_up=.0045, nose=(.84, .84, .0016, -.0010), lips=1.26, mouth=.95, smile=.0018, philtrum=.55,
    eye_open=1.15, eye_tilt=.0014, brow_ridge=.2, cheekbone=.85, cheek=1.15, jaw=.1,
    neck=(.0420, .0475), throat=0, ear=.90, brows=(.0020, .0010, .62, .8), lashes=1.4, stubble=0,
    blush=.62, lipstick=.35)

PEOPLE = [
    # Young, with a narrow face, a small chin, big ears and a snub nose.
    dict(MAN, width=[(0, .975), (-.030, .945), (-.058, .900), (-.075, .880), (-.105, .84)],
         chin_up=.0030, nose=(.90, .96, .0030, -.0012), lips=1.08, mouth=.96, smile=.0024,
         eye_open=1.14, eyes=(.0008, .0004), brow_ridge=.4, cheek=.7, jaw=.2, chin=-.0010,
         ear=1.16, brows=(.0016, .0006, .86, .85), stubble=.08, freckles=.9, throat=.7),
    # A round face with full cheeks, wide eyes, a small nose and freckles.
    dict(WOMAN, tone=0xe6b499, hair=0x7a4825,
         width=[(.020, .985), (-.012, 1.0), (-.030, 1.010), (-.045, 1.005), (-.058, .990),
                (-.075, .970), (-.092, .92), (-.105, .88)],
         chin_up=.0075, nose=(.80, .92, .0034, -.0024), lips=1.16, mouth=1.0, smile=.0030,
         eye_open=1.24, eyes=(.0018, -.0004), cheekbone=.6, cheek=1.9, freckles=1.0, blush=.85),
    # Broad and square, with a wide nose, full lips and a beard.
    dict(MAN, tone=0x8a563b, hair=0x17100c,
         width=[(0, 1.02), (-.030, 1.045), (-.058, 1.085), (-.075, 1.12), (-.092, 1.12),
                (-.105, 1.12)], chin_up=.0010,
         nose=(1.16, 1.40, .0006, -.0016), lips=1.42, mouth=1.12, philtrum=.6, smile=.0012,
         eye_open=.98, eyes=(.0014, 0), brow_ridge=1.2, cheek=1.2, jaw=2.0,
         brows=(.0002, -.0008, 1.35, 1.2), neck=(.0530, .0585), stubble=0, beard=1, blush=.30,
         freckles=.1),
    # A long, slim face: high cheekbones, a straight nose, narrow eyes.
    dict(WOMAN, tone=0xf0c8b0, hair=0xdda768,
         width=[(.055, .985), (.020, .970), (-.012, .965), (-.030, .925), (-.045, .880),
                (-.058, .850), (-.075, .835), (-.092, .84), (-.105, .84)],
         chin_up=-.0020, nose=(.86, .74, -.0012, .0014), lips=1.44, mouth=.92, smile=.0012,
         eye_open=.96, eye_tilt=.0030, eyes=(-.0006, .0010), cheekbone=2.1, cheek=.3, chin=.0008,
         brows=(.0030, .0026, .60, 1.0), relaxed=.0010, blush=.50, freckles=.1, lipstick=.6),
    # The oldest: a long jaw, a big hooked nose, thick brows and lines.
    dict(MAN, tone=0xc9936f, hair=0x2b1c12,
         width=[(0, .985), (-.030, .965), (-.058, .985), (-.075, 1.03), (-.092, 1.08),
                (-.105, 1.10)], chin_up=-.0060,
         nose=(1.14, 1.10, -.0034, .0030), hump=1.0, lips=.72, mouth=1.06, philtrum=.8,
         smile=.0010, eye_open=.86, eye_tilt=-.0006, eyes=(-.0010, 0), brow_ridge=1.5,
         cheekbone=1.5, cheek=.2, jaw=1.5, chin=.0014, cleft=1, age=1.0, ear=1.08,
         brows=(-.0004, .0004, 1.45, 1.25), stubble=.62, blush=.55, freckles=.15),
]
