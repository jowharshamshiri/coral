# Copyright 2026 The coral contributors
# SPDX-License-Identifier: Apache-2.0
"""Writes src/names.rt, the named colors of CSS, from the page of CSS Color Module Level 4.

    curl -fsSLO https://www.w3.org/TR/2026/CRD-css-color-4-20261217/
    python3 -I tools/names.py PAGE > src/names.rt

It takes that page alone, pinned by its hash.
"""

import hashlib
import re
import sys

ADDRESS = "https://www.w3.org/TR/2026/CRD-css-color-4-20261217/"
SHA256 = "911456b62d1b03ca1a39b7f949100b2d1bbc9233d8ec16fd9dcd875ef726d27f"
ROW = re.compile(r'<th scope="row"><dfn [^\n]*id="valdef-color-[a-z]+">([a-z]+)</dfn>\s*<td>#([0-9a-f]{6})')
HEAD = """// Copyright 2026 The coral contributors
// SPDX-License-Identifier: Apache-2.0
//
// This software or document includes material copied from or derived from CSS Color Module Level 4,
// https://www.w3.org/TR/2026/CRD-css-color-4-20261217/. Copyright © 2026 World Wide Web Consortium.
// https://www.w3.org/copyright/software-license-2023/ (its text is in NOTICE)

//! The 148 named colors of CSS, in the order of the alphabet. `tools/names.py` wrote this file: do not edit it.

pub(crate) const NAMES: [(&str, [u8; 3]); 148] = [
"""


def main(argv):
    if len(argv) != 1:
        sys.exit("usage: names.py PAGE")
    with open(argv[0], "rb") as f:
        page = f.read()
    if hashlib.sha256(page).hexdigest() != SHA256:
        sys.exit("names.py: %s is not the page of %s" % (argv[0], ADDRESS))
    rows = ROW.findall(page.decode("utf-8"))
    names = [name for name, _ in rows]
    if len(rows) != 148 or names != sorted(set(names)):
        sys.exit("names.py: expected the 148 named colors in order, found %d" % len(rows))
    out = [HEAD]
    for name, code in rows:
        out.append('    ("%s", [%d, %d, %d]),\n' % ((name,) + tuple(bytes.fromhex(code))))
    out.append("];\n")
    sys.stdout.write("".join(out))


if __name__ == "__main__":
    main(sys.argv[1:])
