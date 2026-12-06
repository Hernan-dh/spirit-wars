shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 body_color : source_color = vec4(0.7, 0.8, 0.9, 1.0);
uniform vec4 spirit_color : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 cell = floor(local_position * 24.0);
	float grain = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float threshold = progress * 1.3 - 0.15;
	if (grain < threshold) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.0, 0.13, grain - threshold);
	ALBEDO = mix(body_color.rgb, spirit_color.rgb * 2.0, clamp(edge + progress * 0.7, 0.0, 1.0));
}
