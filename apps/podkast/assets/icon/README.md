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

Regenerate after editing the SVGs (needs ImageMagick with librsvg):

```bash
res_path=android/app/src/main/res
for d in mdpi:108 hdpi:162 xhdpi:216 xxhdpi:324 xxxhdpi:432; do
  IFS=: read -r n fg <<<"$d"
  magick -background none assets/icon/podkast_foreground.svg -resize "${fg}x${fg}" -strip "${res_path}/mipmap-${n}/ic_launcher_foreground.png"
done
magick -background none assets/icon/podkast.svg -resize 256x256 -strip assets/icon/podkast.png
```
