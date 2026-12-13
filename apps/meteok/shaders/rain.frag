#version 460 core
#include <flutter/runtime_effect.glsl>

// The rain of the maps: the intensity of each pixel of an image, then its
// color in the palette of the app (lib/src/ui/rain_colors.dart).

precision highp float;

// The colors of the legend of AROME, and the ones of the palette.
const int LEGEND = 11;
const int STEPS = 9;

// The zone of the image, in pixels of the screen: left, top, width, height.
uniform vec4 uZone;
// The size of the image, in its pixels.
uniform vec2 uSize;
// 1: an image of AROME. 0: a tile of Rainbow.
uniform float uArome;
// The latitudes of the top and of the bottom of an image of AROME, in radians.
uniform vec2 uLatitudes;
uniform float uOpacity;
// The palette, the weakest rain first: red, green, blue, and its dBZ.
uniform vec4 uPalette[STEPS];
uniform sampler2D uImage;

out vec4 fragColor;

const float PI = 3.14159265358979;

// A height in Mercator, from a latitude.
float mercator(float latitude) {
  return log(tan(PI / 4.0 + latitude / 2.0));
}

// The place of a pixel of the screen in the image, from 0 to 1.
vec2 placeInImage(vec2 position) {
  vec2 place = (position - uZone.xy) / uZone.zw;
  if (uArome < 0.5) return place;
  // The map is in Mercator, and the rows of the image are in latitude.
  float height = mix(mercator(uLatitudes.x), mercator(uLatitudes.y), place.y);
  float latitude = 2.0 * atan(exp(height)) - PI / 2.0;
  float row = (uLatitudes.x - latitude) / (uLatitudes.x - uLatitudes.y);
  return vec2(place.x, row);
}

// The dBZ of a color of AROME: the nearest place on the line of its legend.
// The sides of a step have a color between the two.
float aromeDbz(vec3 color) {
  vec3 legend[LEGEND];
  legend[0] = vec3(75.0, 0.0, 151.0);
  legend[1] = vec3(35.0, 19.0, 195.0);
  legend[2] = vec3(7.0, 55.0, 231.0);
  legend[3] = vec3(0.0, 99.0, 251.0);
  legend[4] = vec3(7.0, 151.0, 251.0);
  legend[5] = vec3(35.0, 195.0, 231.0);
  legend[6] = vec3(75.0, 231.0, 195.0);
  legend[7] = vec3(123.0, 251.0, 151.0);
  legend[8] = vec3(175.0, 251.0, 99.0);
  legend[9] = vec3(215.0, 231.0, 55.0);
  legend[10] = vec3(243.0, 195.0, 19.0);
  float nearest = 1e9;
  float step = 0.0;
  for (int i = 0; i < LEGEND - 1; i++) {
    vec3 line = legend[i + 1] - legend[i];
    vec3 from = color - legend[i];
    float part = clamp(dot(from, line) / dot(line, line), 0.0, 1.0);
    vec3 gap = from - part * line;
    if (dot(gap, gap) < nearest) {
      nearest = dot(gap, gap);
      step = float(i) + part;
    }
  }
  // The middle of the step: the first one is from 8 to 16 dBZ, the others have
  // 4 dBZ.
  return step < 1.0 ? 12.0 + 6.0 * step : 14.0 + 4.0 * step;
}

// The rain of one pixel of the image: its dBZ, and how much it covers.
vec2 rainAt(vec2 pixel) {
  vec2 inside = clamp(pixel, vec2(0.0), uSize - 1.0);
  vec4 color = texture(uImage, (inside + 0.5) / uSize);
  if (color.a < 0.01) return vec2(0.0);
  if (uArome > 0.5) {
    return vec2(aromeDbz(color.rgb / color.a * 255.0), color.a);
  }
  // doc.rainbow.ai/tile_colors: the dBZ + 32, and 128 more for the snow.
  float dbz = mod(floor(color.r * 255.0 + 0.5), 128.0) - 32.0;
  return dbz < uPalette[0].a ? vec2(0.0) : vec2(dbz, 1.0);
}

vec3 paletteColor(float dbz) {
  vec3 color = uPalette[0].rgb;
  for (int i = 1; i < STEPS; i++) {
    float from = uPalette[i - 1].a;
    float part = clamp((dbz - from) / (uPalette[i].a - from), 0.0, 1.0);
    color = mix(color, uPalette[i].rgb, part);
  }
  return color;
}

void main() {
  vec2 place = placeInImage(FlutterFragCoord().xy) * uSize - 0.5;
  // The mean of the rain of the 4 pixels around, not of their colors: a mean
  // of colors is not a color of the legend.
  vec2 first = floor(place);
  vec2 part = place - first;
  vec2 rains[4];
  rains[0] = rainAt(first);
  rains[1] = rainAt(first + vec2(1.0, 0.0));
  rains[2] = rainAt(first + vec2(0.0, 1.0));
  rains[3] = rainAt(first + vec2(1.0, 1.0));
  vec4 cover = vec4(
    rains[0].y * (1.0 - part.x) * (1.0 - part.y),
    rains[1].y * part.x * (1.0 - part.y),
    rains[2].y * (1.0 - part.x) * part.y,
    rains[3].y * part.x * part.y
  );
  float covered = cover.x + cover.y + cover.z + cover.w;
  if (covered < 0.01) {
    fragColor = vec4(0.0);
    return;
  }
  float dbz = dot(cover, vec4(rains[0].x, rains[1].x, rains[2].x, rains[3].x));
  float opacity = uOpacity * smoothstep(0.15, 0.6, covered);
  fragColor = vec4(paletteColor(dbz / covered) * opacity, opacity);
}
