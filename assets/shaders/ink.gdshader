shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Contorno de tinta de toda la imagen: una lámina pegada a la cámara que busca saltos de profundidad y
// de orientación entre puntos vecinos. De lejos se afina hasta desaparecer.

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_texture : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.09, 0.07, 0.16);
uniform float strength : hint_range(0.0, 1.0) = 0.85;
// Grosor en píxeles a 1080 líneas.
uniform float width = 1.35;

const float FADE_NEAR = 9.0;
const float FADE_FAR = 42.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 view_position(vec2 uv, mat4 inverse_projection) {
	vec4 point = inverse_projection * vec4(uv * 2.0 - 1.0, textureLod(depth_texture, uv, 0.0).r, 1.0);
	return point.xyz / point.w;
}

void fragment() {
	vec2 texel = width * max(VIEWPORT_SIZE.y / 1080.0, 0.75) / VIEWPORT_SIZE;
	vec3 center = view_position(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 normal = normalize(textureLod(normal_texture, SCREEN_UV, 0.0).xyz * 2.0 - 1.0);
	float nearest = -center.z;
	float jump = 0.0;
	float bend = 0.0;
	vec2 around[4] = { vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0) };
	for (int i = 0; i < 4; i++) {
		vec2 uv = SCREEN_UV + around[i] * texel;
		vec3 other = view_position(uv, INV_PROJECTION_MATRIX);
		// Distancia al plano del punto central: así un suelo visto de refilón no se llena de rayas.
		jump = max(jump, abs(dot(normal, other - center)));
		bend = max(bend, 1.0 - dot(normal, normalize(textureLod(normal_texture, uv, 0.0).xyz * 2.0 - 1.0)));
		nearest = min(nearest, -other.z);
	}
	float outline = smoothstep(0.012, 0.03, jump / max(nearest * 0.35, 1.0));
	float crease = smoothstep(0.2, 0.5, bend) * 0.65;
	float fade = 1.0 - smoothstep(FADE_NEAR, FADE_FAR, nearest) * 0.85;
	ALBEDO = ink;
	ALPHA = max(outline, crease) * strength * fade;
}
