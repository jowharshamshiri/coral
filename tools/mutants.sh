#!/bin/bash
# Copyright 2026 The coral contributors
# SPDX-License-Identifier: Apache-2.0

# Shows that coral's tests find defects: breaks one thing in each of many copies of the can, and checks that the test
# named for it fails. The copies are packages of one build, which runs JOBS actions at a time (default 4).
#
#   tools/mutants.sh WORK [NAME...]
#
# WORK, which must not exist, gets the copies and the logs. NAMEs run only those mutants. The tests run with proofs off,
# since few contracts speak of a result and the proofs would accept most of these defects.

set -euo pipefail
root=$(dirname "$(dirname "$(realpath "$0")")")
[ $# -ge 1 ] || { echo "usage: $0 WORK [NAME...]" >&2; exit 2; }
[ ! -e "$1" ] || { echo "error: $1 exists" >&2; exit 1; }
mkdir -p "$1"
work=$(realpath "$1")
shift
only=" $* "
names=()
tests=()

# copy NAME: a package with the can's code, whose proofs are off.
copy() {
  mkdir "$work/$1"
  cp -r "$root/src" "$root/specs" "$root/proofs" "$work/$1/"
  sed -E 's/^(rattle_library|rattle_test)\($/&\n    proved = False,/' "$root/BUILD.bazel" > "$work/$1/BUILD.bazel"
}

# mutant NAME TEST FILE OLD NEW: OLD must be in FILE exactly once.
mutant() {
  local name=$1 test=$2 file=$3 old=$4 new=$5 source rest
  source=$(cat "$root/src/$file"; echo .)
  source=${source%.}
  rest=${source#*"$old"}
  [ "$rest" != "$source" ] || { echo "error: $name: $file has no such text" >&2; exit 1; }
  [ "${rest#*"$old"}" = "$rest" ] || { echo "error: $name: $file has that text more than once" >&2; exit 1; }
  grep -F "fn $test()" "$root/src/tests.rt" > /dev/null || { echo "error: $name: there is no test $test" >&2; exit 1; }
  [ "$only" = "  " ] || [[ $only == *" $name "* ]] || return 0
  names+=("$name")
  tests+=("$test")
  copy "$name"
  printf '%s' "${source/"$old"/"$new"}" > "$work/$name/src/$file"
}

cp "$root/MODULE.bazel" "$work/"
copy unbroken

# The matrices: one digit in each, one with rows for columns, and the white points exchanged.
mutant srgb-in every_space_goes_there_and_back convert.rt '[0.4123907992659595, 0.35758433938387796, 0.1804807884018343]' '[0.4123907992659595, 0.35758433938387796, 0.1804817884018343]'
mutant srgb-out every_space_goes_there_and_back convert.rt '[3.2409699419045213, -1.5373831775700935' '[3.2409799419045213, -1.5373831775700935'
mutant p3-in a_color_goes_into_every_space convert.rt '[0.22897456406974884, 0.6917385218365062' '[0.22897456406974884, 0.6917485218365062'
mutant p3-out a_color_goes_into_every_space convert.rt '1.7626640603183468' '1.7626740603183468'
mutant prophoto-in a_color_goes_into_every_space convert.rt '0.13518129740053308' '0.13518229740053308'
mutant prophoto-out a_color_goes_into_every_space convert.rt '1.5082477428451468' '1.5082577428451468'
mutant a98-in a_color_goes_into_every_space convert.rt '0.627363566255466' '0.627364566255466'
mutant a98-out a_color_goes_into_every_space convert.rt '2.041587903810746' '2.041597903810746'
mutant rec2020-in a_color_goes_into_every_space convert.rt '0.677998071518871' '0.677999071518871'
mutant rec2020-out a_color_goes_into_every_space convert.rt '1.616481236634939' '1.616491236634939'
mutant to-d50 a_color_goes_into_every_space convert.rt '0.9904344267538799' '0.9904354267538799'
mutant to-d65 a_color_goes_into_every_space convert.rt '1.0099953980813041' '1.0099963980813041'
mutant oklab-in a_color_goes_into_every_space convert.rt '0.9292868615863434' '0.9292878615863434'
mutant oklab-lms a_color_goes_into_every_space convert.rt '0.7936177747023054' '0.7936187747023054'
mutant oklab-out a_color_goes_into_every_space convert.rt '-0.1055613458156586' '-0.1055623458156586'
mutant oklab-xyz a_color_goes_into_every_space convert.rt '1.112286803280317' '1.112287803280317'
mutant columns a_color_goes_into_every_space convert.rt '[row(m[0], v), row(m[1], v), row(m[2], v)]' '[row([m[0][0], m[1][0], m[2][0]], v), row([m[0][1], m[1][1], m[2][1]], v), row([m[0][2], m[1][2], m[2][2]], v)]'
mutant white-point a_color_goes_into_every_space convert.rt 'xyz_d50_to_lab(apply(&D65_TO_D50, v))' 'xyz_d50_to_lab(v)'

# The curves, Lab and hues.
mutant wrong-curve a_color_goes_into_every_space convert.rt 'channels(Curve::Rec2020, apply(&XYZ_TO_REC2020, v))' 'channels(Curve::Srgb, apply(&XYZ_TO_REC2020, v))'
mutant sign-of-light dark_and_negative_channels_keep_to_the_curve convert.rt 'if v < real(0.0) { -light } else { light }' 'light'
mutant sign-of-channel dark_and_negative_channels_keep_to_the_curve convert.rt 'if v < real(0.0) { -channel } else { channel }' 'channel'
mutant no-straight-part dark_and_negative_channels_keep_to_the_curve convert.rt 'if size <= real(0.04045) {' 'if false {'
mutant lab-epsilon dark_and_negative_channels_keep_to_the_curve convert.rt 'if v > real(LAB_EPSILON) { cube_root(v) }' 'if v <= real(LAB_EPSILON) { cube_root(v) }'
mutant atan2 a_color_goes_into_every_space convert.rt 'crate::real::held(v[2]).atan2(crate::real::held(v[1]))' 'crate::real::held(v[1]).atan2(crate::real::held(v[2]))'
mutant hue-below-zero numbers_are_kept_in_order real.rt 'if rest < real(0.0) { rest + real(360.0) } else { rest }' 'rest'
mutant hue-of-360 numbers_are_kept_in_order real.rt 'if up >= real(360.0) { real(0.0) } else { up }' 'up'
mutant gray-noise a_gray_has_no_saturation_and_no_hue convert.rt 'if room.abs() <= real(HSL_NOISE) { real(0.0) } else { (most - lightness) / room }' '(most - lightness) / room'
mutant hwb-gray hsl_goes_past_the_gamut convert.rt 'if sum >= real(1.0) {' 'if false {'
mutant opposite-hue hsl_goes_past_the_gamut convert.rt 'lightness - spread * part' 'between_ends(lightness - spread * part)
}

fn between_ends(v: Real) -> Real {
    crate::real::between(v, 0.0, 1.0)'

# Gamut mapping.
mutant clip-only a_color_outside_loses_chroma gamut.rt '    let mut clip = clipped(direct);' '    return clipped(direct);
    let mut clip = clipped(direct);'
mutant search-ends a_color_outside_loses_chroma gamut.rt 'for _ in 0..64 {' 'for _ in 0..1 {'
mutant no-slack a_color_inside_stays gamut.rt 'const SLACK: f64 = 0.00000095367431640625;' 'const SLACK: f64 = 0.0;'
mutant not-white past_the_ends_of_lightness_is_white_and_black gamut.rt 'if lightness >= real(1.0) {' 'if false {'
mutant not-black past_the_ends_of_lightness_is_white_and_black gamut.rt 'if lightness <= real(0.0) {' 'if false {'
mutant hsl-unbounded a_color_inside_stays space.rt 'Space::Hsl | Space::Hwb => Some(Space::Srgb),' 'Space::Hsl | Space::Hwb => None,'
mutant gray-hue a_color_inside_stays color.rt 'if space != rgb && self.is_in_gamut(space) {' 'if false {'

# Mixing.
mutant not-by-alpha a_mix_is_multiplied_by_alpha_but_for_the_hue mix.rt 'let (x, y) = (x * a, y * b);' ''
mutant hue-by-alpha a_mix_is_multiplied_by_alpha_but_for_the_hue mix.rt 'if i == Some(n) {' 'if false {'
mutant longer-is-shorter the_four_ways_round mix.rt 'if d > zero && d < half {' 'if false {'
mutant equal-hues-stay the_four_ways_round mix.rt '} else if d > -half && d <= zero {' '} else if d > -half && d < zero {'
mutant increasing the_four_ways_round mix.rt 'if d < zero { b + full } else { b }' 'b'
mutant none-as-zero a_missing_component_is_taken_from_the_other_color mix.rt 'let (x0, y0) = paired(x[0], y[0], mx & 1 != 0, my & 1 != 0);' 'let (x0, y0) = (x[0], y[0]);'
mutant alpha-none a_missing_component_is_taken_from_the_other_color mix.rt '(real(1.0), real(1.0))' '(real(0.0), real(0.0))'
mutant none-lost what_is_missing_is_carried_to_another_space mix.rt '            out |= same;' '            out |= 0;'
mutant set-lost what_is_missing_is_carried_to_another_space mix.rt 'if is_left && is_whole { out | (7 & !found) } else { out }' 'out'
mutant gray-keeps-hue a_gray_loses_its_hue_where_it_is_converted mix.rt 'Space::Oklch => c[1] <= real(0.000004),' 'Space::Oklch => false,'
mutant own-gray-loses-hue a_gray_loses_its_hue_where_it_is_converted mix.rt 'if self.space() == space {' 'if false {'
mutant lightness-free past_the_ends_alpha_and_lightness_are_held mix.rt 'Space::Oklab | Space::Oklch => [between(c[0], 0.0, 1.0), c[1], c[2]],' ''

# Numbers and equality.
mutant nan-kept numbers_are_kept_in_order real.rt '    } else if number == number {
        number
    } else {
        0.0
    }' '    } else {
        number
    }'
mutant negative-zero numbers_are_kept_in_order real.rt '(value + real(0.0)).to_bits()' 'value.to_bits()'
mutant alpha-of-none a_missing_component_is_none_and_counts_as_zero color.rt 'if self.missing & ALPHA != 0 { None } else { Some(self.alpha) }' 'Some(self.alpha)'
mutant function-name arguments_without_text css.rt '            ("rgba", Function::Rgb),' '            ("rgba", Function::Hsl),'
mutant legacy-kept legacy_stays_in_srgb_only color.rt 'wanted && self.missing == 0 && self.space.may_be_legacy()' 'wanted && self.missing == 0'
mutant legacy-equal equal_colors_do_all_the_same color.rt 'if wanted && self.missing == 0 && self.space.may_be_legacy() { Color { is_legacy: true, ..self } }' 'if false { self }'

# Text.
mutant hex-alpha hex_codes css.rt '4 => (double(d[0]), double(d[1]), double(d[2]), double(d[3])),' '4 => (double(d[0]), double(d[1]), double(d[2]), 255),'
mutant alpha-by-255 hex_codes css.rt 'if (hundredths * 255 + 50) / 100 == wide {' 'if false {'
mutant last-name names color.rt 'for (known, [red, green, blue]) in NAMES.iter() {' 'for (known, [red, green, blue]) in NAMES.iter().take(147) {'
mutant context names css.rt 'if is_one_of(name, &OF_CONTEXT) { Problem::Context } else { Problem::Name }' 'Problem::Name'
mutant comma-none commas css.rt 'if matches!(argument, Component::Missing) {
            return Err((Problem::CommaNone, at));' 'if false {
            return Err((Problem::CommaNone, at));'
mutant comma-kinds commas css.rt 'Function::Rgb if kinds[2] != kinds[0] => Err((Problem::CommaKinds, 2)),' ''
mutant commas-everywhere commas css.rt 'if !matches!(function, Function::Rgb | Function::Hsl) {' 'if false {'
mutant hue-percentage hues_have_units css.rt 'Component::Percentage(_) => Err((Problem::HuePercentage, at)),' 'Component::Percentage(n) => Ok(real(n)),'
mutant grad hues_have_units css.rt '            0.9' '            1.0'
mutant saturation-held rgb_and_hsl_and_hwb css.rt 'at_least_zero(fraction(a[1], 1)?), fraction(a[2], 2)?]' 'in_range(fraction(a[1], 1)?), fraction(a[2], 2)?]'
mutant point-alone numbers_end_where_css_ends_them css.rt "if self.peek(0) == b'.' && is_digit(self.peek(1)) {" "if self.peek(0) == b'.' {"
mutant infinite-hue numbers_end_where_css_ends_them css.rt 'Ok(if (hue - hue) == real(0.0) { hue } else { real(0.0) })' 'Ok(hue)'
mutant after the_ends_of_the_text css.rt 'if reader.at < text.len() { reader.refuse(Problem::After) } else { Ok(color) }' 'Ok(color)'
mutant open-comment the_ends_of_the_text css.rt 'None => return self.refuse(Problem::Comment),' 'None => self.step(2),'
mutant unclosed the_ends_of_the_text css.rt '        if self.is_at_end() {
            return self.refuse(Problem::Unclosed);
        }
        if self.peek(0) != b' '        if self.is_at_end() {
            self.at = 0;
            return self.refuse(Problem::Unclosed);
        }
        if self.peek(0) != b'
mutant minus-zero writing write.rt 'if short == "-0" { "0" } else { short }' 'short'
mutant decimals writing write.rt '{:.6}' '{:.7}'
mutant rounded-alpha-legacy writing write.rt 'let is_opaque = alpha.as_str() == "1";' 'let is_opaque = color.opacity() >= 1.0;'
mutant rounded-alpha writing write.rt 'else if alpha.as_str() != "1" {' 'else if color.opacity() < 1.0 {'
mutant plain-hsl writing write.rt 'space.may_be_legacy() && missing == 0' 'false'
mutant relative-held arguments_without_text css.rt 'let is_held = syntax != Syntax::Relative;' 'let is_held = true;'

[ ${#names[@]} -gt 0 ] || { echo "error: no mutant has such a name" >&2; exit 1; }
status=0
(cd "$work" && "$root/tools/bazel.sh" test --keep_going --jobs="${JOBS:-4}" --test_output=errors //...) > "$work/build.log" 2>&1 || status=$?
(cd "$work" && "$root/tools/bazel.sh" shutdown)
log_of() { echo "$work/bazel-testlogs/$1/coral_test/test.log"; }

# Without a defect every test has to pass, or a failure would say nothing. Bazel's status is 3 when only tests fail.
[ "$status" = 3 ] || { echo "error: the build ended with $status and not with failed tests: see $work/build.log" >&2; exit 1; }
grep -E '^//unbroken:coral_test .*PASSED' "$work/build.log" > /dev/null ||
  { echo "error: the tests do not pass on the code as it is: see $work/build.log" >&2; exit 1; }

missed=0
for i in "${!names[@]}"; do
  name=${names[i]}
  test=${tests[i]}
  if grep -E "$test.*(FAILED|failed)|(FAILED|failed).*$test" "$(log_of "$name")" > /dev/null; then
    echo "found   $name: the test $test fails"
  else
    echo "MISSED  $name: the test $test does not fail: see $(log_of "$name")"
    missed=1
  fi
done
[ $missed = 0 ] || exit 1
echo "every defect was found: ${#names[@]}"
