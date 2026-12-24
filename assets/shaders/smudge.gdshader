shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
// Roña de un cristal: churretes de borde recortado que van menguando al frotar. Cada celda lleva en el
// alfa del color cuánta suciedad le queda; el dibujo sale del mundo, así que las celdas no se notan.

uniform vec3 dirt : source_color = vec3(0.5, 0.4, 0.26);
uniform vec3 film : source_color = vec3(0.72, 0.64, 0.46);

varying vec3 world_position;
varying flat float left;

#define TOON_SURFACE
#include "res://assets/shaders/toon_light.gdshaderinc"

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Mientras quede algo, que se vea: si no, el jugador no sabría dónde frotar.
	left = COLOR.a > 0.0 ? mix(0.45, 1.0, COLOR.a) : 0.0;
}

#include "res://assets/shaders/noise.gdshaderinc"

void fragment() {
	vec2 plane = vec2(world_position.x + world_position.z, world_position.y);
	// Estirado en vertical: la suciedad chorrea.
	float grime = value_noise(plane * vec2(2.1, 1.3)) * 0.65 + value_noise(plane * vec2(5.2, 2.6) + 4.0) * 0.35;
	float soft = fwidth(grime) + 0.004;
	float blots = smoothstep(1.0 - soft, 1.0 + soft, grime + left * 0.46);
	float haze = smoothstep(1.0 - soft, 1.0 + soft, grime + left * 0.6);
	ALBEDO = mix(film, dirt, blots);
	ALPHA = max(max(blots * 0.8, haze * 0.45), 0.2) * step(0.01, left);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
