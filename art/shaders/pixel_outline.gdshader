shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, skip_vertex_transform;
// Full-screen pass in the 3D view: darkens pixels on the near side of a depth
// break, giving every object a crisp 1-pixel outline like hand-drawn pixel art.

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float edge_ratio = 0.12;
uniform float darkness : hint_range(0.0, 1.0) = 0.4;
uniform vec3 line_tint : source_color = vec3(0.08, 0.09, 0.1);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float c = lin_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float far_n = max(
		max(lin_depth(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX),
			lin_depth(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX)),
		max(lin_depth(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX),
			lin_depth(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX)));
	float edge = step(c * edge_ratio, far_n - c) * step(c, 22.0);
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	ALBEDO = mix(col, line_tint, edge * darkness);
}
