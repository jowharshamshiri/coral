# Conformance

`run.sh` runs coral on what another program makes of the same colors, and fails if a number is too far off. It needs an
installed Rattle toolchain 0.27.376.

`expected.txt` is from [coloraide](https://pypi.org/project/coloraide/8.18/) 8.18, a Python package of another author, which CSS Color 4
itself names for its gamut mapping. `tools/expected.py` writes it, with colors of a fixed seed, and `SHA256SUMS` pins it.

| Lines | Cases | What |
|---|---|---|
| `convert SPACE COLOR SPACE COLOR` | 2,520 | Twelve colors of each space, half of them also outside sRGB, in each other space |
| `map oklch COLOR SPACE COLOR` | 420 | Colors of Oklch, mapped into each RGB space by the method `minde-chroma` in Oklch, whose steps are CSS's |
| `mix SPACE HUE COLOR ALPHA COLOR ALPHA T COLOR ALPHA` | 648 | Mixes in each space, by each way round the hue where there is one |

Numbers are as CSS has them, but HSL's and HWB's fractions are from 0 to 1.

- **How close:** a component may be 1e-9 off, as a part of what it goes to: 1, 100 in Lab and LCH, 360 for a hue.
- **ProPhoto:** coloraide works its matrices out from primaries of four figures, and CSS from six, which makes 1.7e-5.
  `tools/expected.py` puts CSS's matrices into it.
- **A98:** its curve is so steep at 0 that a channel which should be 0 comes out near 1e-7 in both programs. Both under 1e-6 count as equal.
- **Hues** are compared on the circle, and only where chroma or saturation is over a thousandth.
- **Not compared:** what is `none` or powerless, for which coloraide has options of its own, and CSS text. `src/tests.rt` has those by hand.

**The standard's examples.** Its page draws a swatch beside many colors, by their sRGB form in two to four digits. `run.sh EXAMPLES` reads both as CSS
text and compares them, to 0.006. They are not in this repository; `tools/examples.py` takes them from the page:

```sh
curl -fsSL -o page.html https://www.w3.org/TR/2026/CRD-css-color-4-20261217/
python3 -I tools/examples.py page.html > examples.txt
conformance/run.sh examples.txt
```

None of this folder is part of the can.
