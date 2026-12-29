shader_type spatial;
// Pared pintada: zócalo alto de un color, una raya y el resto de otro, según la altura en el mundo.
// Por fuera puede llevar ladrillos sueltos dibujados. Nada de relieve: el estilo es de dibujo.

uniform vec3 upper : source_color = vec3(0.9);
uniform vec3 lower : source_color = vec3(0.4, 0.6, 0.6);
uniform vec3 stripe : source_color = vec3(1.0);
// Altura del zócalo pintado; 0 si la pared es de un solo color.
uniform float band_height = 1.15;
uniform bool bricks = false;
// Altura del suelo de su planta.
uniform float base = 0.0;

const float STRIPE = 0.07;
const vec2 BRICK = vec2(0.62, 0.24);

varying vec3 world_position;
varying vec3 world_normal;

#define TOON_SURFACE
#include "res://assets/shaders/toon_light.gdshaderinc"

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

#include "res://assets/shaders/noise.gdshaderinc"

void fragment() {
	vec2 plane = vec2(abs(world_normal.x) > 0.5 ? world_position.z : world_position.x, world_position.y - base);
	float soft = fwidth(world_position.y) + 0.0001;
	vec3 color = upper;
	if (band_height > 0.0) {
		color = mix(lower, upper, smoothstep(band_height - soft, band_height + soft, plane.y));
		float in_stripe = smoothstep(band_height - soft, band_height, plane.y) * (1.0 - smoothstep(band_height + STRIPE - soft, band_height + STRIPE, plane.y));
		color = mix(color, stripe, in_stripe);
	}
	if (bricks) {
		// Grupitos de ladrillos aquí y allá, como los pinta un dibujante.
		vec2 uv = plane / BRICK;
		uv.x += mod(floor(uv.y), 2.0) * 0.5;
		vec2 cell = floor(uv);
		float patchy = step(0.62, value_noise(plane * 0.55 + 3.0)) * step(0.35, hash(cell));
		vec2 margin = min(fract(uv), 1.0 - fract(uv)) * BRICK;
		vec2 blur = fwidth(plane) + 0.0001;
		float inside = smoothstep(0.02, 0.02 + blur.x, margin.x) * smoothstep(0.02, 0.02 + blur.y, margin.y);
		color = mix(color, lower * (0.9 + 0.2 * hash(cell + 5.0)), patchy * inside);
	}
	// Brochazos anchos muy leves y un degradado hacia el suelo.
	color *= 0.97 + 0.05 * smoothstep(0.4, 0.6, value_noise(plane * vec2(0.5, 0.8)));
	color *= mix(vec3(0.8, 0.79, 0.88), vec3(1.0), smoothstep(-0.1, 0.9, plane.y));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
