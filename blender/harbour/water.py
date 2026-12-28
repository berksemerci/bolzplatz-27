# SPDX-License-Identifier: GPL-2.0-or-later
"""Paints the waves of the harbour's water as a picture that repeats: RG the
slopes of small waves (0.5 is level), B where foam gathers. Imported by
textures.py."""
import numpy as np

import noise as n


def waves(size=512):
    low = n.fractal(size, 301, 3, 14, 0.8, stretch=(0.8, 1.2))
    small = n.fractal(size, 302, 12, 60, 0.6)
    # Crests are narrower than troughs.
    height = np.exp(0.42 * low) + 0.16 * np.exp(0.5 * small)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * size / 90.0
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * size / 90.0
    f1, f2, _ = n.cells(size, 26, 26, 303)
    dx2, dy2 = n.fractal(size, 304, 3, 40, 0.9) * 9, n.fractal(size, 305, 3, 40, 0.9) * 9
    web = n.shift(n.step(0.22, 0.02, f2 - f1), dx2, dy2)
    web = web * n.step(-0.4, 1.0, n.fractal(size, 306, 3, 20, 0.9))
    print("waves lean", float(np.abs(dx).mean()), float(np.abs(dx).max()))
    return np.clip(np.stack([dx * 0.5 + 0.5, dy * 0.5 + 0.5, web], -1), 0.0, 1.0)
