# App icon

- `podkast.svg`: the icon (rounded square, purple gradient, a microphone
  made of K). Source of `podkast.png` (in-app logo).
- `podkast_foreground.svg`: the glyph alone, scaled into the adaptive-icon
  safe zone (66/108). Source of `mipmap-*/ic_launcher_foreground.png`; the
  adaptive background is `res/drawable/ic_launcher_background.xml`. Keep more
  space above the microphone than under it (a test measures it).
- The glyph is made of small K of different sizes. The SVG has one K
  (`id="k"`); each `<use>` line puts it at a place, with its angle and its
  size. Keep the K apart: they must not touch.
- Change these together (a test compares them): the `<use>` lines of the two
  SVGs and the place of their glyph (Android shows 72 of the 108 dp: the one
  of the logo is 1.5 times larger); the gradient of the SVG, the adaptive background and `AppLogo.color`.

- `podkast_dev.png` and `android/app/src/dev/res/`: the icon of the dev app.
  It is the same drawing, smaller, with a band "DEV". It has no SVG of its
  own: the task makes it from the two SVGs.

Make the PNG files of all the apps again after a change of an SVG (needs
ImageMagick with librsvg):

```bash
mise run local:make-icons
```
