#version 460 core
// The lens (glass.ts LENS_SKSL, ported from SkSL to a Flutter ImageFilter shader for BackdropFilter): a thick-glass
// refraction that magnifies toward the centre, shears hard at the bevelled rim, bends the three colour channels by
// slightly different amounts, and drags the picture inside with the motion so the "liquid" lags the glass.
// u_size and u_texture are set by the engine (the backdrop, in its own pixels); c is given as a share of the size and
// r and slosh as shares of its width, so the shader does not depend on the backdrop's resolution.
#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;
uniform vec2 c;
uniform float r;
uniform float amount;   // how thick the glass is
uniform float bezel;    // how much of the radius is the bevelled edge
uniform float disp;     // dispersion: how far apart the three channels land
uniform vec2 slosh;     // how far the picture inside is dragged along with the motion
uniform sampler2D u_texture;

out vec4 fragColor;

vec4 image(vec2 p) {
  // Blink: no GLES flip here; Flutter 3.50 already hands the backdrop over upright on OpenGLES (the extra flip drew
  // the page upside down on an emulator).
  vec2 uv = p / u_size;
  return texture(u_texture, uv);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 cp = c * u_size;
  float rp = r * u_size.x;
  vec2 d = (p - cp) / rp;
  float rr = length(d);
  if (rr >= 1.0) { fragColor = image(p); return; }
  // a thick lens: the whole interior magnifies, and the bevel at the rim pulls hard — content crossing it stretches
  // along the edge
  float bev = smoothstep(1.0 - bezel, 1.0, rr);
  float k = amount * (0.42 + 0.58 * bev * bev);
  // the liquid inside lags the glass: the picture is dragged along with the motion, most at the centre and not at
  // all at the rim, and settles back
  vec2 back = (p - cp) * k + slosh * u_size.x * (1.0 - rr * rr);
  vec4 cr = image(p - back * (1.0 + disp));
  vec4 cg = image(p - back);
  vec4 cb = image(p - back * (1.0 - disp));
  float aa = max(cg.a, max(cr.a, cb.a));
  fragColor = vec4(cr.r, cg.g, cb.b, aa);
}
