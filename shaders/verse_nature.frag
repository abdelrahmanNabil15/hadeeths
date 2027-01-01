#version 460 core
#include <flutter/runtime_effect.glsl>

// A photograph that breathes: the sky drifts, grass sways or water ripples, stars twinkle, a little
// mist passes at the horizon; then it is graded and its edges darkened.
precision mediump float;

uniform vec2 uSize;     // the picture's own box, in pixels
uniform vec2 uOrigin;   // its corner on the canvas
uniform vec2 uPhoto;    // the photograph's size
uniform highp float uTime;
uniform float uHorizon; // from the top, 0 to 1
uniform float uDrift;   // of the sky
uniform float uSway;    // of the ground
uniform float uWater;   // the ground is water
uniform float uStars;
uniform float uZoom;
uniform float uFocus;   // the middle of the picture, across
uniform float uBright;
uniform float uColour;  // 0 grey, 1 as photographed
uniform vec3 uTint;
uniform sampler2D uImage;

out vec4 fragColor;

highp float hash(highp vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

highp float noise(highp vec2 p) {
  highp vec2 i = floor(p);
  highp vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 photo(vec2 u) {
  return texture(uImage, clamp(u, vec2(0.002), vec2(0.998))).rgb;
}

void main() {
  highp vec2 v = (FlutterFragCoord().xy - uOrigin) / uSize;
  float ratio = (uSize.x / uSize.y) / (uPhoto.x / uPhoto.y);
  vec2 k = (ratio > 1.0 ? vec2(1.0, 1.0 / ratio) : vec2(ratio, 1.0)) / uZoom;
  // A wide band looks at the horizon.
  vec2 c = vec2(clamp(uFocus, k.x * 0.5, 1.0 - k.x * 0.5),
                clamp(mix(0.5, uHorizon, step(1.0, ratio)), k.y * 0.5, 1.0 - k.y * 0.5));
  highp vec2 u = c + (v - 0.5) * k;

  float light = dot(photo(u), vec3(0.333));
  float sky = smoothstep(uHorizon + 0.02, uHorizon - 0.14, u.y) * smoothstep(0.10, 0.34, light);
  float ground = smoothstep(uHorizon, uHorizon + 0.25, u.y);

  vec2 move;
  if (uWater > 0.5) {
    move = vec2(sin(u.y * 260.0 + uTime * 2.6) * 0.4 + sin(u.y * 120.0 - uTime * 1.7) * 0.6, 0.0)
        * uSway * 0.55 * ground;
  } else {
    move = vec2(noise(vec2(u.x * 14.0 - uTime * 1.3, u.y * 9.0 + uTime * 0.3)) - 0.5, 0.0)
        * 2.0 * uSway * ground * (1.0 + 0.7 * sin(uTime * 0.8 + u.x * 5.0));
  }
  // Two drifts, half a turn apart, each unseen when it jumps back.
  vec2 way = vec2(1.0, -0.12) * uDrift * sky;
  float a = fract(uTime * 0.085);
  float b = fract(uTime * 0.085 + 0.5);
  vec3 col = mix(photo(u + move - way * (a - 0.5)), photo(u + move - way * (b - 0.5)),
                 abs(a * 2.0 - 1.0));

  float grey = dot(col, vec3(0.3, 0.59, 0.11));
  if (uStars > 0.0) {
    col += col * smoothstep(0.35, 0.7, grey) * (noise(u * 260.0 + uTime * 2.0) - 0.5) * 1.1 * uStars;
  }
  col = mix(vec3(grey), col, uColour) * uTint * uBright;
  col = mix(col, col * col * (3.0 - 2.0 * col), 0.45);
  float mist = noise(vec2(u.x * 3.0 - uTime * 0.10, u.y * 6.0)) * 0.6
      + noise(vec2(u.x * 7.0 - uTime * 0.16, u.y * 12.0)) * 0.3;
  col += uTint * 0.10 * uBright * smoothstep(0.42, 0.8, mist)
      * smoothstep(0.30, 0.0, abs(u.y - uHorizon - 0.03)) * (1.0 - uStars * 0.7);
  vec2 q = v - 0.5;
  col *= 1.0 - dot(q, q) * 0.95;
  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
