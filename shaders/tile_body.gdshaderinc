// 타일 기둥. 블록 텍스처에 층의 띠와 윗면 가장자리 선을 더하고, 낮을수록 어둡게 해 높이를 셀 수 있게 한다.
// 기둥은 최대 높이만큼 길고, 바닥(base_y) 아래로 내려간 부분은 그리지 않는다.

uniform float level_height = 0.45;
uniform float base_y = -0.45;
uniform sampler2D block_texture : source_color, filter_linear, repeat_disable;
uniform vec3 level_colors[4] : source_color;
// 0 = 블록 색 그대로, 1 = 높이별 명도(납작 뷰)
uniform float palette_mix : hint_range(0.0, 1.0) = 0.2;

varying vec3 local_position;
varying float world_y;
varying float level;
varying vec3 face_normal;

void vertex() {
	local_position = VERTEX;
	face_normal = NORMAL;
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	level = clamp(MODEL_MATRIX[3].y / level_height, 0.0, 3.0);
}

float brightness(vec3 color) {
	return dot(color, vec3(0.2126, 0.7152, 0.0722));
}

void fragment() {
	if (world_y < base_y) {
		discard;
	}
	int lower_level = int(floor(level));
	vec3 palette = mix(level_colors[lower_level], level_colors[min(lower_level + 1, 3)], fract(level));
	vec3 color = texture(block_texture, UV).rgb;
	bool is_grass = color.g > color.r;
	float shade = sqrt(brightness(palette) / brightness(level_colors[3]));
	color = is_grass ? mix(color, palette, palette_mix) : color * mix(1.0, shade, 0.7);
	if (is_grass && local_position.y > -0.06 * level_height) {
		float edge = 0.5 - max(abs(local_position.x), abs(local_position.z));
		color *= mix(0.42, 1.0, smoothstep(0.012, 0.028, edge));
	} else if (!is_grass) {
		float depth = -local_position.y / level_height;
		float band = abs(depth - round(depth)) * level_height;
		color *= mod(floor(depth), 2.0) < 0.5 ? 1.0 : 0.88;
		color *= mix(0.45, 1.0, smoothstep(0.008, 0.02, band));
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef SEE_THROUGH
	ALPHA = 0.3;
#endif
}
