shader_type spatial;
// 지형에 가려진 이동 경로를 흐리게 비춘다. 유닛이 그려진 자리(스텐실 1)에는 비추지 않는다.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_inverted, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

void vertex() {
	if (!OUTPUT_IS_SRGB) {  // 웹용 렌더러는 정점 색을 그대로 내보낸다
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * 0.4;
}
