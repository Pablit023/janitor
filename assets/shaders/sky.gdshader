shader_type sky;
// Cielo pintado: degradado limpio, nubes de bordes recortados de día y luna con estrellas de noche.

uniform vec3 top : source_color = vec3(0.2, 0.55, 0.92);
uniform vec3 horizon : source_color = vec3(0.75, 0.91, 0.98);
uniform vec3 cloud : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_shade : source_color = vec3(0.76, 0.84, 0.95);
uniform float night : hint_range(0.0, 1.0) = 0.0;

const vec3 MOON = vec3(-0.42, 0.55, 0.72);

#include "res://assets/shaders/noise.gdshaderinc"

float puffs(vec2 p) {
	return value_noise(p) * 0.55 + value_noise(p * 2.1 + 7.1) * 0.3 + value_noise(p * 4.3 + 3.7) * 0.15;
}

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon, top, smoothstep(0.0, 0.6, height));
	if (EYEDIR.y > 0.02) {
		vec2 plane = EYEDIR.xz / (EYEDIR.y + 0.22) * 1.5;
		float body = puffs(plane);
		float cover = smoothstep(0.56, 0.585, body) * smoothstep(0.02, 0.14, EYEDIR.y);
		// La panza de la nube, en sombra.
		float shade = smoothstep(0.64, 0.66, puffs(plane + vec2(0.1, 0.16)));
		color = mix(color, mix(cloud_shade, cloud, shade), cover * mix(0.95, 0.16, night));
		vec2 grid = EYEDIR.xz / (EYEDIR.y + 0.35) * 26.0;
		vec2 star = fract(grid) - 0.5 - (vec2(hash(floor(grid)), hash(floor(grid) + 3.0)) - 0.5) * 0.7;
		color += vec3(0.85, 0.9, 1.0) * night * step(0.86, hash(floor(grid) + 8.0)) * (1.0 - smoothstep(0.04, 0.09, length(star)));
		float moon = dot(EYEDIR, normalize(MOON));
		color = mix(color, vec3(1.0, 0.96, 0.82), night * smoothstep(0.9965, 0.997, moon));
		color += vec3(0.25, 0.3, 0.5) * night * smoothstep(0.95, 1.0, moon) * 0.5;
	}
	COLOR = color * mix(1.25, 1.0, night);
}
