// 타일 기둥. 층마다 옆면에 띠를 긋고 윗면 가장자리를 강조해 높이를 셀 수 있게 한다.
// 기둥은 최대 높이만큼 길고, 바닥(base_y) 아래로 내려간 부분은 그리지 않는다.

uniform float level_height = 0.45;
uniform float base_y = -0.45;
uniform vec3 stone : source_color = vec3(0.77, 0.68, 0.50);
uniform vec3 level_colors[4] : source_color;
// 0 = 높이와 무관한 단색, 1 = 높이별 명도(납작 뷰)
uniform float palette_mix : hint_range(0.0, 1.0) = 0.2;

varying vec3 local_position;
varying float world_y;
varying float level;
varying vec2 cell_origin;
varying vec3 face_normal;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 inside = smoothstep(0.0, 1.0, fract(point));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), inside.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), inside.x), inside.y);
}

void vertex() {
	local_position = VERTEX;
	face_normal = NORMAL;
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	cell_origin = MODEL_MATRIX[3].xz;
	level = clamp(MODEL_MATRIX[3].y / level_height, 0.0, 3.0);
}

void fragment() {
	if (world_y < base_y) {
		discard;
	}
	int lower_level = int(floor(level));
	vec3 palette = mix(level_colors[lower_level], level_colors[min(lower_level + 1, 3)], fract(level));
	vec3 color = mix(stone, palette, palette_mix);
	if (face_normal.y > 0.5) {
		vec2 point = local_position.xz;
		float edge = 0.5 - max(abs(point.x), abs(point.y));
		color *= 0.93 + 0.14 * noise((point + cell_origin) * 9.0) * noise((point + cell_origin) * 3.0 + 7.0) * 2.0;
		color *= 1.0 + 0.16 * (1.0 - smoothstep(0.03, 0.06, edge));
		color *= mix(0.42, 1.0, smoothstep(0.012, 0.028, edge));
	} else {
		float along = abs(face_normal.x) > 0.5 ? local_position.z : local_position.x;
		float depth = -local_position.y / level_height;
		float layer = floor(depth + 0.001);
		float band = min(fract(depth), 1.0 - fract(depth)) * level_height;
		vec2 grain = vec2((along + cell_origin.x + cell_origin.y) * 7.0, depth * 9.0 + layer * 5.0);
		color *= 0.88 + 0.2 * noise(grain);
		color *= mod(layer, 2.0) < 0.5 ? 1.0 : 0.88;
		color *= mix(0.45, 1.0, smoothstep(0.008, 0.02, band));
		color *= mix(0.6, 1.0, smoothstep(0.006, 0.02, 0.5 - abs(along)));
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef SEE_THROUGH
	ALPHA = 0.3;
#endif
}
