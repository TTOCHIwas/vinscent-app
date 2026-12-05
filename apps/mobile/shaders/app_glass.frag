#version 460 core

#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;
uniform sampler2D u_texture;
uniform float u_pixel_ratio;
uniform float u_refraction;
uniform float u_corner_radius;
uniform float u_dark;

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
  vec2 centered = position - half_size;
  vec2 normal;
  float inset;
  if (u_corner_radius < 0.0) {
    float radius = min(half_size.x, half_size.y);
    vec2 segment = vec2(clamp(centered.x, -half_size.x + radius, half_size.x - radius), 0.0);
    vec2 radial = centered - segment;
    float radial_length = length(radial);
    normal = radial / max(radial_length, 0.001);
    inset = radius - radial_length;
  } else {
    float radius = clamp(u_corner_radius * max(u_pixel_ratio, 1.0), 0.001, min(half_size.x, half_size.y));
    vec2 corner = abs(centered) - half_size + vec2(radius);
    vec2 radial = max(corner, vec2(0.0));
    float radial_length = length(radial);
    normal = radial_length > 0.001
        ? radial * sign(centered) / radial_length
        : (corner.x > corner.y ? vec2(sign(centered.x), 0.0) : vec2(0.0, sign(centered.y)));
    inset = radius - radial_length - min(max(corner.x, corner.y), 0.0);
  }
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
    color = mix(color, vec3(luminance), 0.25);
    color = mix(color, vec3(0.03), 0.40);
    float dark_luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
    float dark_lift = clamp((0.08 - dark_luminance) /
        max(1.0 - dark_luminance, 0.001), 0.0, 1.0);
    color = mix(color, vec3(1.0), dark_lift);
    dark_luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
    color *= min(1.0, 0.34 / max(dark_luminance, 0.001));
  } else {
    float lift = clamp((0.83 - luminance) /
        max(1.0 - luminance, 0.001), 0.0, 1.0);
    color = mix(color, vec3(1.0), lift);
  }
  vec2 light_direction = normalize(vec2(-0.55, -0.83));
  float highlight = pow(max(dot(normal, light_direction), 0.0), 5.0) * rim;
  float shade = pow(max(dot(normal, -light_direction), 0.0), 3.0) * rim;
  color = mix(color, vec3(1.0), highlight * (u_dark > 0.5 ? 0.16 : 0.48));
  color *= 1.0 - shade * 0.055;
  frag_color = vec4(color, 1.0);
}
