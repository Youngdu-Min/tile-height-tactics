shader_type spatial;
// TilePainter 가 그리는 표시. 정점 색의 알파에 깜빡임(UV.x = 진폭)을 더한다.
// 모든 표시가 TIME 하나를 쓰므로 영역 전체가 같은 박자로 깜빡인다.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void vertex() {
	if (!OUTPUT_IS_SRGB) {  // 웹용 렌더러는 정점 색을 그대로 내보낸다
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(COLOR.a + UV.x * (0.5 + 0.5 * sin(TIME * 2.94)), 0.0, 1.0);
}
