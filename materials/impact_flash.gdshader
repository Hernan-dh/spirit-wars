shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 impact_color : source_color = vec4(1.0);
uniform float intensity = 0.0;
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = impact_color.rgb * (0.5 + rim);
	ALPHA = intensity * (0.18 + rim * 0.6);
}
