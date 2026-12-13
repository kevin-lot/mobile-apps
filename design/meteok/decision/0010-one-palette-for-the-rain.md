# 0010. One palette for the rain of the three maps
- Date: 2026-12-13
- Status: accepted

## Context
Each source gave its own colors: a light rain was purple on the maps of AROME,
and light blue on the one of Rainbow. One color did not have one meaning.

- The WMS of AROME has one style for its rain, and no other palette.
- Rainbow has ten palettes, and none is the one of AROME. It also gives the
  raw values, with `color=dbz_u8`.

## Decision
### One shader
`shaders/rain.frag` finds the intensity of each pixel, in dBZ, then gives it its
color. `RainPainter` draws with it, for the two sources:

| Source | What the shader reads | Where |
|---|---|---|
| Rainbow | The raw value: the red is the dBZ + 32, and 128 more for the snow | `tileBuilder` of the `TileLayer` |
| AROME | The color of Météo-France, and its place in the legend | `MercatorOverlayImage` |

### The palette
The one of a radar: blue, green, yellow, red, purple. It is in
`lib/src/ui/rain_colors.dart`, from 8 to 44 dBZ. A weaker value is no rain, and
a stronger one has the last color. It is the same in light mode and in dark
mode, as the base map.

### The legend of AROME
Météo-France does not publish it: the address of the legend in its
GetCapabilities does not work. We measured it on 2026-12-13, with the raw values
of its WCS (in mm/h, with dBZ = 10 × log10(200 × rain^1.6)):

| dBZ | Color | dBZ | Color |
|---|---|---|---|
| 8 to 16 | 75, 0, 151 | 36 to 40 | 75, 231, 195 |
| 16 to 20 | 35, 19, 195 | 40 to 44 | 123, 251, 151 |
| 20 to 24 | 7, 55, 231 | 44 to 48 | 175, 251, 99 |
| 24 to 28 | 0, 99, 251 | 48 to 52 | 215, 231, 55 |
| 28 to 32 | 7, 151, 251 | 52 to 56 | 243, 195, 19 |
| 32 to 36 | 35, 195, 231 | | |

The last two come from the models of the overseas territories: no rain in
France was as strong on that day. Their dBZ follow the steps before them.

### The place of the rows
The shader also changes the latitudes of AROME into Mercator, for each pixel of
the screen. This replaces the slices of
[decision 0009](0009-rain-in-the-layers-of-flutter-map.md). `MapCamera` still
gives the place of the corners.

## Other options
- The nearest palette of Rainbow: the colors stay different.
- A new image in Dart after the download: no shader, but up to 5 million pixels
  to change for each image, and the slices stay.
- The raw values of AROME, from its WCS: exact, but 6 MB for an image of 86 kB.

## Consequences
- One color has one meaning on the three maps. To change the palette, change
  one file.
- AROME gives steps of 4 dBZ, and Rainbow gives each dBZ: a limit between two
  colors is less precise on the maps of AROME.
- If Météo-France changes its colors, ours are wrong, with no error. To measure
  the legend again, compare an image of the WMS with the WCS.
- `main` loads the shader before the first screen, and the tests load it in
  `setUpAll`.
- The mean of the pixels is a mean of dBZ, not of colors: a new image format
  must do the same.
