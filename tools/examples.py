# Copyright 2026 The coral contributors
# SPDX-License-Identifier: Apache-2.0
"""Writes the examples of CSS Color Module Level 4 that show a color beside its sRGB form, for conformance/run.sh.

    curl -fsSLO https://www.w3.org/TR/2026/CRD-css-color-4-20261217/
    python3 -I tools/examples.py PAGE > EXAMPLES

Those that are a name are left out. Each line is the color's CSS text, a tab, and the sRGB form that the page draws beside it. They are not kept in the repository.
"""

import hashlib
import html
import re
import sys

SHA256 = "911456b62d1b03ca1a39b7f949100b2d1bbc9233d8ec16fd9dcd875ef726d27f"
SWATCH = re.compile(r'<span class="?swatch"? style="--color: ([^"]+)"></span>(.{0,1500})', re.S)
COLOR = re.compile(r"\s*((?:rgba?|hsla?|hwb|lab|lch|oklab|oklch|color)\([^()]*\)|#[0-9a-fA-F]+\b)")


def main(argv):
    if len(argv) != 1:
        sys.exit("usage: examples.py PAGE")
    with open(argv[0], "rb") as f:
        page = f.read()
    if hashlib.sha256(page).hexdigest() != SHA256:
        sys.exit("examples.py: %s is not the page that it is written for" % argv[0])
    seen = set()
    for swatch, after in SWATCH.findall(page.decode("utf-8")):
        found = COLOR.match(html.unescape(re.sub(r"<[^>]*>", "", after)))
        if found:
            seen.add((" ".join(found[1].split()), " ".join(html.unescape(swatch).split())))
    for text, swatch in sorted(seen):
        print("%s\t%s" % (text, swatch))


main(sys.argv[1:])
