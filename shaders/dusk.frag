#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform vec4 uBase;
uniform vec4 uGlowA;
uniform vec4 uGlowB;
uniform vec4 uGlowC;

out vec4 fragColor;

float blob(vec2 uv, vec2 center, float radius) {
  float d = distance(uv, center);
  return smoothstep(radius, 0.0, d);
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float t = uTime * 0.05;
  vec2 a = vec2(0.30 + 0.20 * sin(t * 1.3), 0.25 + 0.10 * cos(t * 0.9));
  vec2 b = vec2(0.75 + 0.15 * cos(t * 1.1), 0.45 + 0.15 * sin(t * 0.7));
  vec2 c = vec2(0.45 + 0.25 * sin(t * 0.6 + 2.0), 0.80 + 0.08 * cos(t * 1.4));
  vec3 color = uBase.rgb;
  color = mix(color, uGlowA.rgb, blob(uv, a, 0.65) * uGlowA.a);
  color = mix(color, uGlowB.rgb, blob(uv, b, 0.60) * uGlowB.a);
  color = mix(color, uGlowC.rgb, blob(uv, c, 0.70) * uGlowC.a);
  fragColor = vec4(color, 1.0);
}
