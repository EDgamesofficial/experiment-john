shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float progress : hint_range(0, 1) = 0.0;

void fragment() {
 vec2 p = UV * 2.0 - 1.0;
 float angle = atan(p.y, p.x + 0.00001);
 float wave = length(p) + sin(angle * 9.0) * 0.027 + cos(angle * 17.0) * 0.012;
 float radius = mix(0.10, 0.89, progress);
 float front = 1.0 - smoothstep(0.0, mix(0.12, 0.043, progress), abs(wave - radius));
 float flecks = 0.65 + 0.35 * sin(angle * 38.0 + wave * 139.0);
 ALBEDO = vec3(0.70, 0.58, 0.43);
 ALPHA = front * flecks * (1.0 - progress) * 0.37;
}
