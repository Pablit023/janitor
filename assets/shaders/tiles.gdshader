shader_type spatial;
// Suelo, techo o pared de baldosas (o tablones) dibujado a partir de la posición en el mundo, así que
// vale para cualquier pieza plana sin preparar UV. Colores planos, junta limpia y alguna marca suelta.

uniform vec3 color_a : source_color = vec3(0.8, 0.78, 0.72);
uniform vec3 color_b : source_color = vec3(0.74, 0.71, 0.65);
uniform vec3 grout : source_color = vec3(0.55, 0.53, 0.5);
uniform float tile_size = 1.0;
uniform float grout_width = 0.03;
// Tablones alargados y contrapeados en lugar de baldosas cuadradas.
uniform bool planks = false;
// Para paredes alicatadas: las baldosas suben en vertical en lugar de ir por el suelo.
uniform bool wall = false;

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
	vec2 plane = wall ? vec2(world_position.x + world_position.z, world_position.y) : world_position.xz;
	vec2 uv = plane / tile_size;
	vec2 gap = vec2(grout_width / tile_size);
	// Antes de contrapear: el salto entre filas daría derivadas enormes y rayas a trozos.
	vec2 soft = fwidth(uv) * 1.2;
	if (planks) {
		uv.x = uv.x / 6.0 + floor(uv.y) * 0.37;
		gap.x /= 6.0;
		soft.x /= 6.0;
	}
	vec2 cell = floor(uv);
	vec2 inside = fract(uv);
	float shade = hash(cell);
	float mixing = planks ? floor(shade * 3.0) * 0.5 : mod(cell.x + cell.y, 2.0);
	vec3 base = mix(color_a, color_b, mixing) * (0.97 + 0.06 * floor(shade * 3.0) * 0.5);

	// De lejos, junta y marcas se desvanecen para que no hagan aguas.
	float fade = clamp(1.0 - max(soft.x, soft.y) * 4.0, 0.0, 1.0);
	vec2 edge = min(inside, 1.0 - inside);
	vec2 line = 1.0 - smoothstep(gap * 0.5 - soft * 0.5, gap * 0.5 + soft * 0.5, edge);
	if (planks) {
		// Una veta corta en algunos tablones.
		float vein = step(0.55, hash(cell + 9.0)) * step(0.2, inside.x) * step(inside.x, 0.2 + 0.5 * shade);
		float away = abs(inside.y - (0.3 + 0.4 * hash(cell + 4.0)));
		base = mix(base, grout, vein * (1.0 - smoothstep(0.02, 0.02 + soft.y, away)) * 0.35 * fade);
	} else {
		// Un destello en la esquina de cada baldosa, la pista de que está pulida.
		vec2 corner = inside - vec2(0.12);
		float glint = step(0.0, corner.x) * step(0.0, corner.y) * step(corner.x + corner.y, 0.16) * step(0.7, shade);
		base = mix(base, vec3(1.0), glint * 0.22 * fade);
	}
	ALBEDO = mix(base, grout, max(line.x, line.y) * mix(0.35, 1.0, fade));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
