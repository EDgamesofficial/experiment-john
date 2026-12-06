shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform vec4 drops[12];
uniform int drop_count = 0;
varying vec2 plane_point;

void vertex() {
 plane_point = VERTEX.xz;
}

float smooth_union(float a, float b, float width) {
 float mix_weight = max(width - abs(a - b), 0.0) / width;
 return min(a, b) - mix_weight * mix_weight * width * 0.25;
}

void fragment() {
 float edge = 2.0;
 for (int i = 0; i < drop_count; i++) {
  vec4 drop = drops[i];
  vec2 offset = plane_point - drop.xy;
  float angle = atan(offset.y, offset.x + 0.00001);
  float variation = sin(angle * 3.0 + drop.w) * 0.087 + cos(angle * 7.0 - drop.w) * 0.055;
  float footprint = length(offset * vec2(0.94, 1.10)) - drop.z * (1.0 + variation);
  edge = smooth_union(edge, footprint, 0.035);
 }
 float grain = cos(plane_point.x * 91.0 + plane_point.y * 68.0) * sin(plane_point.y * 134.0);
 edge += grain * 0.004;
 if (edge > 0.0) {
  discard;
 }
 float thickness = smoothstep(0.0, 0.075, -edge);
 ALBEDO = mix(vec3(0.28, 0.052, 0.087), vec3(0.105, 0.014, 0.028), thickness);
 ALBEDO *= 1.0 + grain * 0.035;
 ROUGHNESS = mix(0.43, 0.26, thickness);
 SPECULAR = 0.35;
}
