shader_type spatial;
// 지형에 가려진 예고와 범위를 앞 블록 위로 비춘다. 앞 칸의 표시와 헷갈리지 않게 빗금으로 그린다.
// 유닛이 그려진 자리(스텐실 1)에는 비추지 않는다.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_inverted, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

// 빗금 간격(픽셀)
const float STRIPE = 9.0;

void vertex() {
	if (!OUTPUT_IS_SRGB) {  // 웹용 렌더러는 정점 색을 그대로 내보낸다
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	float phase = fract((FRAGCOORD.x + FRAGCOORD.y) / STRIPE);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * step(phase, 0.45);
}
