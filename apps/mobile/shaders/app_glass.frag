#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;
uniform sampler2D u_texture;
uniform float u_pixel_ratio;
uniform float u_refraction;
uniform float u_corner_radius;
uniform float u_dark;
uniform float u_panel;

out vec4 frag_color;

vec3 sample_backdrop(vec2 position) {
  vec2 uv = clamp(position / max(u_size, vec2(1.0)), vec2(0.0), vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  vec4 sample_color = texture(u_texture, uv);
  return sample_color.rgb + vec3(1.0 - sample_color.a);
}

void main() {
  vec2 position = FlutterFragCoord().xy;
  vec2 half_size = u_size * 0.5;
  float radius = u_corner_radius < 0.0 ? min(half_size.x, half_size.y) :
      clamp(u_corner_radius * max(u_pixel_ratio, 1.0), 0.001, min(half_size.x, half_size.y));
  vec2 centered = position - half_size;
  vec2 corner = abs(centered) - half_size + vec2(radius);
  vec2 radial = max(corner, vec2(0.0));
  float radial_length = length(radial);
  vec2 normal = radial_length > 0.001
      ? radial * sign(centered) / radial_length
      : (corner.x > corner.y ? vec2(sign(centered.x), 0.0) : vec2(0.0, sign(centered.y)));
  float inset = radius - radial_length - min(max(corner.x, corner.y), 0.0);
  float pixel_ratio = max(u_pixel_ratio, 1.0);
  float rim = smoothstep(0.0, 1.5 * pixel_ratio, inset) *
      (1.0 - smoothstep(2.0 * pixel_ratio, 9.0 * pixel_ratio, inset));
  vec2 refracted = position - normal * rim * 3.5 * pixel_ratio * u_refraction;
  float blur = 2.2 * pixel_ratio;
  vec3 color = sample_backdrop(refracted) * 0.28;
  color += sample_backdrop(refracted + vec2(blur, 0.0)) * 0.11;
  color += sample_backdrop(refracted - vec2(blur, 0.0)) * 0.11;
  color += sample_backdrop(refracted + vec2(0.0, blur)) * 0.11;
  color += sample_backdrop(refracted - vec2(0.0, blur)) * 0.11;
  color += sample_backdrop(refracted + vec2(blur, blur)) * 0.07;
  color += sample_backdrop(refracted + vec2(-blur, blur)) * 0.07;
  color += sample_backdrop(refracted + vec2(blur, -blur)) * 0.07;
  color += sample_backdrop(refracted - vec2(blur, blur)) * 0.07;
  float luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
  if (u_dark > 0.5) {
    color = mix(color, vec3(0.025, 0.035, 0.03), mix(0.40, 0.54, u_panel));
    float dark_luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
    color *= min(1.0, mix(0.34, 0.24, u_panel) / max(dark_luminance, 0.001));
  } else {
    float lift = clamp((mix(0.83, 0.89, u_panel) - luminance) /
        max(1.0 - luminance, 0.001), 0.0, 1.0);
    color = mix(color, vec3(1.0), lift);
  }
  vec2 light_direction = normalize(vec2(-0.55, -0.83));
  float highlight = pow(max(dot(normal, light_direction), 0.0), 5.0) * rim;
  float shade = pow(max(dot(normal, -light_direction), 0.0), 3.0) * rim;
  color = mix(color, vec3(1.0), highlight * 0.48);
  color *= 1.0 - shade * 0.055;
  frag_color = vec4(color, 1.0);
}
