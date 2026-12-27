# coral

Colors for Rattle programs: convert them between sRGB, Display P3, Lab, Oklab, Oklch, HSL and other spaces, mix them, bring them
into the range of a screen, and read and write them as CSS text. The numbers are those of CSS Color Module Level 4.

```rattle
use coral::{Color, Hue, Mix, Space};

/// 256 colors from orange to a deep blue, as bytes for a screen: even to the eye, since they are mixed in Oklab.
pub fn gradient() -> [[u8; 4]; 256] {
    let orange = Color::rgb8(255, 140, 0);
    let blue = Color::new(Space::Oklch, [0.4, 0.15, 260.0]);
    let mix = Mix::new(orange, blue, Space::Oklab, Hue::Shorter);
    let mut colors = [[0; 4]; 256];
    for i in 0..=255u8 {
        colors[i as usize] = mix.at(i as f64 / 255.0).to_rgb8();
    }
    colors
}
```

`Color::new` never fails: **it takes a NaN as 0, and a number over 10¹⁵ in size as 10¹⁵, without a word.** A program that works
components out, and wants to know of such a fault, looks before it calls.

## Spaces

| `Space` | Its three components | For |
|---|---|---|
| `Srgb` | Red, green, blue, 0 to 1 | Most screens and pictures |
| `LinearSrgb` | The same as amounts of light | Adding light up, as in blending and scaling pictures |
| `DisplayP3`, `LinearDisplayP3` | Red, green, blue, 0 to 1 | Newer screens, which show more colors |
| `A98Rgb`, `ProphotoRgb`, `Rec2020` | Red, green, blue, 0 to 1 | Photographs, and television in ultra-high definition |
| `XyzD50`, `XyzD65` | X, Y, Z; white has Y = 1 | What the other spaces are defined by |
| `Lab` | Lightness 0 to 100, a, b | Measuring colors, as in print |
| `Lch` | Lightness 0 to 100, chroma, hue | The same by hue |
| `Oklab` | Lightness 0 to 1, a, b | Mixing colors, evenly to the eye |
| `Oklch` | Lightness 0 to 1, chroma, hue | Choosing colors: lighter, more vivid, another hue |
| `Hsl` | Hue, saturation 0 to 1, lightness 0 to 1 | Color pickers; not even to the eye |
| `Hwb` | Hue, whiteness 0 to 1, blackness 0 to 1 | The same |

A hue is in degrees and is kept from 0 to below 360. The other components may lie outside the ranges above: a color of a wide space has
channels under 0 or over 1 in a narrow one.

## Interface

```rattle
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Color { /* private */ }       // 40 bytes

impl Color {
    pub fn new(space: Space, components: [f64; 3]) -> Color;       // opaque
    pub fn rgb8(red: u8, green: u8, blue: u8) -> Color;
    pub fn named(name: &str) -> Option<Color>;
    pub fn with_alpha(self, alpha: f64) -> Color;
    pub fn space(self) -> Space;
    pub fn values(self) -> [f64; 4];                               // the components, and alpha
    pub fn to(self, space: Space) -> Color;
    pub fn is_in_gamut(self, space: Space) -> bool;
    pub fn mapped_to(self, space: Space) -> Color;
    pub fn to_rgb8(self) -> [u8; 4];                               // mapped to sRGB, and alpha

    pub fn parse(text: &str) -> Result<Color, ColorError>;         // and FromStr; Display writes

    pub fn without(self, component: usize) -> Color;               // "none", see below
    pub fn components(self) -> [Option<f64>; 3];
    pub fn alpha(self) -> Option<f64>;
    pub fn carried_to(self, space: Space) -> Color;
    pub fn is_legacy(self) -> bool;
    pub fn as_legacy(self) -> Color;
    pub fn from_css(function: Function, arguments: [Component; 3], alpha: Option<Component>, syntax: Syntax)
        -> Result<Color, ColorError>;
}

impl Space {
    pub fn named(name: &str) -> Option<Space>;
    pub fn name(self) -> &'static str;
    pub fn hue_index(self) -> Option<usize>;
}

pub enum Hue { Shorter, Longer, Increasing, Decreasing }           // Hue::named(&str)

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Mix { /* private */ }

impl Mix {
    pub fn new(from: Color, to: Color, space: Space, hue: Hue) -> Mix;
    pub fn at(self, t: f64) -> Color;                              // 0 is `from`, 1 is `to`
}

impl ColorError {
    pub fn position(self) -> Option<usize>;
}

pub mod css {
    pub enum Function { Rgb, Hsl, Hwb, Lab, Lch, Oklab, Oklch, Color(Space) }    // Function::named(&str)
    pub enum Component { Number(f64), Percentage(f64), Degrees(f64), Missing }
    pub enum Syntax { Commas, Spaces, Relative }
}
```

## What each does

**`to` or `mapped_to`.** `to` gives the same color in another space, and its numbers may be ones that the space cannot show.
`mapped_to` gives one that it can: the color itself, or one of the same lightness and hue with less chroma, by the search of CSS Color 4,
section 13.2. White and black are what is left at the ends of lightness.

| Space | `is_in_gamut` | `mapped_to` |
|---|---|---|
| The RGB spaces | Whether each channel is from 0 to 1. It may lie 2⁻²⁰ outside, for the rounding of a conversion | Each channel is then from 0 to 1 |
| `Hsl`, `Hwb` | Whether the color is in sRGB | Mapped to sRGB, in HSL or HWB |
| XYZ, `Lab`, `Lch`, `Oklab`, `Oklch` | Always true: they have no bounds | The same as `to` |

**Mixing.** `Mix::new` makes two colors ready once, and `at` is asked for each point. Colors are multiplied by their alpha while they are
mixed, so what is transparent lends no color. A hue goes round by the way that `Hue` names; by `Longer` two equal hues go once round. `t`
may lie outside 0 to 1: alpha and lightness are then held to their ranges.

**`==`.** Two colors are equal if every function gives the same for both. Red in sRGB does not equal red in Oklab, and
`Color::rgb8(255, 0, 0)` does not equal `Color::new(Space::Srgb, [1.0, 0.0, 0.0])`, since CSS writes them differently. To ask whether
two colors look the same, compare `to_rgb8()` of both.

## CSS text

```rattle
use coral::{Color, ColorError};

/// `text` as a see-through color for a style sheet: "#ff8c00" gives "rgba(255, 140, 0, 0.6)".
pub fn faded(text: &str) -> Result<String, ColorError> {
    let color = Color::parse(text)?;
    Ok(color.with_alpha(0.6).to_string())
}
```

| `parse` reads | `parse` refuses, each with an error of its own |
|---|---|
| `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`; the 148 names; `transparent` | Any other name; `currentcolor` and the names of system colors, which depend on where they are used |
| `rgb()`, `rgba()`, `hsl()`, `hsla()`, `hwb()`, `lab()`, `lch()`, `oklab()`, `oklch()`, `color()` | `color-mix()`, `light-dark()`, `contrast-color()`, relative colors (`from`) |
| Numbers, percentages, `deg`, `grad`, `rad`, `turn` and `none`, with commas or spaces, in any case, with comments | `calc()` and the like, `var()`, escapes with a backslash |

The text has to be one whole color, with nothing after it. Where CSS closes what is left open at the end of a file, `parse` refuses it. The
error prints as a sentence, never repeats the text, and gives the position in bytes.

**Legacy.** CSS writes a color as `rgb(...)` if it was given as a hex code, a name, `rgb()`, `hsl()` or `hwb()`, and calls it legacy; any other
color of sRGB is `color(srgb ...)`. So a color remembers it:

| | By |
|---|---|
| Set | `rgb8`, `named`, `as_legacy`; `parse` and `from_css` of those forms, if nothing is `none` |
| Kept | `with_alpha`; `to` and `mapped_to` into `Srgb`, `Hsl` or `Hwb` |
| Lost | `to` and `mapped_to` into another space; `without`, `carried_to`, `Mix::at` |

It changes no number. Text has six decimals at most, and no exponent; an alpha that rounds to 1 is left out. HSL and HWB are written as sRGB, unless something is `none`.

**`none`.** A component of CSS, or alpha, may be `none`: it says nothing, as the hue of a gray does. A mix takes it from the other color, and
everything else reads it as 0. `components` and `alpha` give `None` for it and `values` 0, so `alpha` tells an alpha of `none` from one of
0. `without` makes a component or alpha `none`. `carried_to` is the conversion that a mix makes: what is `none` stays so where the other
space has a component of the same meaning, and the hue of what turns out to be a gray becomes `none`.

**For programs that read CSS themselves,** `from_css` has the rules of each function, apart from the text: hand it the arguments once
`calc()` and units are resolved. `Syntax::Relative` is for a relative color, whose `rgb()` and `hwb()` are not held to the gamut.

## Limits

- **Numbers:** no component is over 10¹⁵ in size. Alpha is from 0 to 1.
- **Text:** none on length. The time is linear in it.
- **Memory:** only writing text allocates.
- **Exactness:** see [Standard](#standard).

## What is proved

`rack build` checks these claims, with Rattle toolchain 0.27.376.

| | Claim |
|---|---|
| Every function and method | **Total**: it ends and never panics, for every input. That does not cover running out of memory or stack. |
| Every index in them | **In bounds.** |
| `Color::values` | **None of the four numbers is a NaN**, whatever the color was made of. |
| `Display` of `Color` and of `ColorError` | Writing one into a string never fails. |
| Every function and method | Does nothing beside giving its result but **allocate** (`specs/Allows.antt`): no file, clock or device. A crate that proves such a limit of itself can call them. |

**Only tested:** that the colors are right, that hues, alpha and sizes are in their ranges, and what is read and written.

Rattle is experimental research software: a proof is checked by that toolchain, under the assumptions that the
toolchain's proof report states. A program built with proofs off has only the tests.

## Standard

CSS Color Module Level 4, the W3C Candidate Recommendation Draft of [2026-12-17](https://www.w3.org/TR/2026/CRD-css-color-4-20261217/):
sections 4 to 13 and 15, but for what depends on a page.

`conformance/` compares coral with coloraide 8.18, a Python package of another author. The largest difference of a component, as a part of what
it goes to (1, 100 in Lab and LCH, 360 for a hue):

| | Cases | Largest difference |
|---|---|---|
| Conversions into HSL | 168 | 7.4e-13 |
| Conversions into each other space | 168 each | 5.4e-15 |
| Mapping into the RGB spaces | 420 | 4.1e-14 |
| Mixing, by each way round the hue | 648 | 1.6e-16 |

It bounds them at 1e-9. In A98 a channel that should be 0 can come out as 1e-7, since its curve is steep there. 40 colors that the standard
shows beside their sRGB form agree to the digits given there.

## What it does not do

- It adapts to no white points but D50 and D65, and knows no CMYK, HSV, CAM16, spectra or ICC profiles.
- It measures no differences or contrast between colors, makes no palettes and blends no layers.
- It reads no style sheets: `parse` takes one color.

## Licence

Apache-2.0. The matrices of the color spaces and the names of colors are from CSS Color Module Level 4, under the
[W3C Software and Document License](https://www.w3.org/copyright/software-license-2023/): `NOTICE` has its text and says what was changed.
