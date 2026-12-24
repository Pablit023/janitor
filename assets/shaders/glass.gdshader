shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Cristal o espejo de dibujo: un tinte claro y dos destellos en diagonal.

uniform vec4 tint : source_color = vec4(0.72, 0.93, 1.0, 0.1);
uniform float streak_alpha = 0.3;
// Luz que le llega: de noche los destellos se apagan.
uniform float brightness = 1.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float slant = (world_position.x + world_position.z) + world_position.y * 0.7;
	float lane = fract(slant / 2.6);
	float soft = fwidth(slant / 2.6) + 0.0001;
	float streak = smoothstep(0.1, 0.1 + soft, lane) * (1.0 - smoothstep(0.2, 0.2 + soft, lane));
	streak += smoothstep(0.25, 0.25 + soft, lane) * (1.0 - smoothstep(0.28, 0.28 + soft, lane));
	ALBEDO = mix(tint.rgb, vec3(1.0), streak) * brightness;
	ALPHA = mix(tint.a, max(tint.a, streak_alpha * brightness), streak);
}
