# App icon

Change an SVG, then build: there is no other step and no PNG file.

- `background.svg`: the gradient. Its middle is `AppLogo.color` (a test
  compares them).
- `foreground.svg`: a microphone made of K, with no background. Keep
  more space above the microphone than under it (a test measures it).

The glyph is made of small K of different sizes. The SVG has one K
(`id="k"`); each `<use>` line puts it at a place, with its angle and its
size. Keep the K apart: they must not touch.

Each SVG is one layer of an adaptive icon of Android, 108 dp wide. The phone
shows the 72 dp in the middle: draw the glyph from 171 to 853 of the 1024.

Who reads them:

- The logo in the app: `LogoLayers` of `shared_ui` shows the SVGs.
- The launcher icon: `logo.gradle.kts` of `shared_ui` converts them, at each
  build, to `@drawable/logo_background` and `@drawable/logo_foreground`.
  The converter does not know `<mask>`, `<image>` and the `<use>` of another
  file: the build stops and tells it.
- The dev app: it takes the same layers, makes the glyph smaller and adds
  `dev_band.svg` of `shared_ui`. `ic_launcher_foreground.xml` of `src/dev`
  and `LogoLayers.devInsets` give its place (a test compares them).
