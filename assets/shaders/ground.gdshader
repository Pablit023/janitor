shader_type spatial;
// Terreno de fuera (césped o asfalto): manchas de dos tonos con el borde recortado y marcas sueltas.

uniform vec3 color_a : source_color = vec3(0.4, 0.7, 0.35);
uniform vec3 color_b : source_color = vec3(0.5, 0.78, 0.4);
uniform vec3 mark : source_color = vec3(0.3, 0.58, 0.3);
// Matas de hierba; sin esto, solo piedrecitas.
uniform bool grass = true;

varying vec3 world_position;

#define TOON_SURFACE
#include "res://assets/shaders/toon_light.gdshaderinc"

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://assets/shaders/noise.gdshaderinc"

void fragment() {
	vec2 plane = world_position.xz;
	float cover = value_noise(plane * 0.22) * 0.7 + value_noise(plane * 0.7 + 5.0) * 0.3;
	float soft = fwidth(cover) + 0.004;
	vec3 color = mix(color_a, color_b, smoothstep(0.5 - soft, 0.5 + soft, cover));

	vec2 grid = plane / (grass ? 0.9 : 1.3);
	vec2 cell = floor(grid);
	vec2 at = fract(grid) - 0.5 - (vec2(hash(cell), hash(cell + 4.0)) - 0.5) * 0.5;
	float blur = fwidth(grid.x) + fwidth(grid.y) + 0.0001;
	float shape;
	if (grass) {
		// Tres briznas en abanico.
		shape = 1.0;
		for (int i = -1; i <= 1; i++) {
			vec2 blade = vec2(at.x - float(i) * 0.09 - at.y * float(i) * 0.6, at.y);
			shape = min(shape, abs(blade.x) * 1.6 + max(abs(blade.y) - 0.09, 0.0) * 3.0);
		}
		shape -= 0.03;
	} else {
		shape = length(at) - 0.05;
	}
	float fade = clamp(1.0 - blur * 5.0, 0.0, 1.0);
	color = mix(color, mark, (1.0 - smoothstep(0.0, blur, shape)) * step(0.55, hash(cell + 9.0)) * fade);
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
