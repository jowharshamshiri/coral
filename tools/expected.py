# Copyright 2026 The coral contributors
# SPDX-License-Identifier: Apache-2.0
#
# /// script
# requires-python = ">=3.13,<3.14"
# dependencies = ["coloraide==8.18"]
# ///
"""Writes conformance/expected.txt: colors and what coloraide, a program of another author, makes of them.

    uv run --locked --script tools/expected.py > conformance/expected.txt

uv takes Python and coloraide as tools/expected.py.lock pins them, by hash. The colors are of a fixed seed, so each run
writes the same. conformance/README.md says what the lines are.
"""

import math
import random
import sys

from coloraide.everything import ColorAll as Color
from coloraide.spaces import prophoto_rgb_linear

# coloraide works ProPhoto's matrices out from primaries of four figures, and CSS from six. These are CSS's.
prophoto_rgb_linear.RGB_TO_XYZ[:] = [
    [0.79776664490064230, 0.13518129740053308, 0.03134773412839220],
    [0.28807482881940130, 0.71183523424187300, 0.00008993693872564],
    [0, 0, 0.82510460251046020],
]
prophoto_rgb_linear.XYZ_TO_RGB[:] = [
    [1.34578688164715830, -0.25557208737979464, -0.05110186497554526],
    [-0.54463070512490190, 1.50824774284514680, 0.02052744743642139],
    [0, 0, 1.21196754563894520],
]

RGB = ["srgb", "srgb-linear", "display-p3", "display-p3-linear", "a98-rgb", "prophoto-rgb", "rec2020"]
SPACES = RGB + ["xyz-d50", "xyz-d65", "lab", "lch", "oklab", "oklch", "hsl", "hwb"]
HUES = {"hsl": 0, "hwb": 0, "lch": 2, "oklch": 2}


def numbers(color):
    return [0.0 if math.isnan(x) else x for x in color.coords()]


def text(values):
    return " ".join("%.17g" % (x + 0.0) for x in values)


def some(space, wide):
    """A random color of the space, and with `wide` one that sRGB may not hold."""
    more = 0.25 if wide else 0.0
    r = random.random
    if space in RGB:
        return [r() * (1 + 2 * more) - more for _ in range(3)]
    if space.startswith("xyz"):
        return [r() for _ in range(3)] if wide else numbers(Color("srgb", [r(), r(), r()]).convert(space))
    if space == "lab":
        return [r() * 100, r() * 200 - 100, r() * 200 - 100]
    if space == "lch":
        return [r() * 100, r() * (150 if wide else 40), r() * 360]
    if space == "oklab":
        return [r(), r() * 0.8 - 0.4, r() * 0.8 - 0.4]
    if space == "oklch":
        return [r(), r() * (0.4 if wide else 0.1), r() * 360]
    if space == "hsl":
        return [r() * 360, r(), r()]
    white = r()
    return [r() * 360, white, r() * (1 - white)]


def main():
    random.seed(20261217)
    out = []
    for space in SPACES:
        for i in range(12):
            c = some(space, i % 2 == 1)
            color = Color(space, c)
            for to in SPACES:
                if to != space:
                    out.append("convert %s %s %s %s" % (space, text(c), to, text(numbers(color.convert(to)))))
    for to in RGB:
        for _ in range(60):
            c = [random.random(), random.random() * 0.45, random.random() * 360]
            color = Color("oklch", c).convert(to).fit(to, method="minde-chroma", pspace="oklch")
            out.append("map oklch %s %s %s" % (text(c), to, text(numbers(color))))
    for space in SPACES:
        for hue in ["shorter", "longer", "increasing", "decreasing"] if space in HUES else ["shorter"]:
            for _ in range(6):
                a, b = some(space, False), some(space, False)
                alphas = [random.random() * 0.9 + 0.1, random.random() * 0.9 + 0.1]
                between = Color.interpolate(
                    [Color(space, a, alphas[0]), Color(space, b, alphas[1])],
                    space=space, hue=hue, premultiplied=True,
                )
                for t in (0.0, 0.3, 0.5, 1.0):
                    mixed = between(t)
                    out.append("mix %s %s %s %s %s %s %s %s" % (
                        space, hue, text(a), text(alphas[:1]), text(b), text(alphas[1:]), text([t]),
                        text(numbers(mixed) + [mixed.alpha()])))
    sys.stdout.write("\n".join(out) + "\n")


main()
