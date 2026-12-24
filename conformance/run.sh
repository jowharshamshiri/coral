#!/bin/bash
# Copyright 2026 The coral contributors
# SPDX-License-Identifier: Apache-2.0

# Runs coral on the cases of expected.txt, after checking that it is the file SHA256SUMS pins, and on the standard's
# examples if a file of them is named. It fails if the file differs or a case fails.
#
#   conformance/run.sh [EXAMPLES]
#
# tools/examples.py writes EXAMPLES from the standard's page.

set -euo pipefail
examples=()
[ $# = 0 ] || examples=("$(realpath "$1")")
cd "$(dirname "$(realpath "$0")")"
sha256sum --check --strict --quiet SHA256SUMS
../tools/bazel.sh build //:conformance
bazel-bin/conformance "${examples[@]}"
