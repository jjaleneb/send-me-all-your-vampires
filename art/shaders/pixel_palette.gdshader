shader_type canvas_item;
// Applied to the low-res 3D view. Snaps colors to a limited set of levels
// with an ordered 4x4 Bayer dither, so gradients (fog, lighting, sky)
// break into pixel-art bands instead of smooth blends.

uniform float levels : hint_range(2.0, 32.0) = 9.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.55;
uniform float saturation : hint_range(0.0, 2.0) = 0.9;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	ivec2 p = ivec2(floor(UV * vec2(textureSize(TEXTURE, 0)))) % 4;
	float b = BAYER[p.y * 4 + p.x] / 16.0;
	float t = 0.5 + (b - 0.5) * dither_strength;
	float grey = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(vec3(grey), c.rgb, saturation);
	col = floor(col * (levels - 1.0) + t) / (levels - 1.0);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
