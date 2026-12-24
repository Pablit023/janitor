shader_type spatial;
// Suelo, techo o pared de baldosas (o tablones) dibujado a partir de la posición en el mundo,
// así que vale para cualquier pieza plana sin preparar UV. Cada baldosa tiene su tono, un
// veteado suave, el canto biselado y la junta hundida, para que no parezca un color plano.

uniform vec3 color_a : source_color = vec3(0.8, 0.78, 0.72);
uniform vec3 color_b : source_color = vec3(0.74, 0.71, 0.65);
uniform vec3 grout : source_color = vec3(0.55, 0.53, 0.5);
uniform float tile_size = 1.0;
uniform float grout_width = 0.03;
uniform float surface_roughness : hint_range(0.0, 1.0) = 0.6;
// Tablones alargados y contrapeados en lugar de baldosas cuadradas.
uniform bool planks = false;
// Para paredes alicatadas: las baldosas suben en vertical en lugar de ir por el suelo.
uniform bool wall = false;
// Cuánto se nota el veteado o la suciedad dentro de cada baldosa.
uniform float mottling : hint_range(0.0, 1.0) = 0.35;
// Cuánto se hunde la junta (relieve).
uniform float bevel : hint_range(0.0, 2.0) = 1.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return value_noise(p) * 0.55 + value_noise(p * 2.3 + 7.1) * 0.3 + value_noise(p * 5.1 + 3.7) * 0.15;
}

void fragment() {
	// Ejes de la superficie en el mundo: el suelo usa XZ; una pared, su horizontal y la altura.
	vec3 axis_u = wall ? normalize(vec3(-world_normal.z, 0.0, world_normal.x)) : vec3(1.0, 0.0, 0.0);
	vec3 axis_v = wall ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec2 plane = wall ? vec2(world_position.x + world_position.z, world_position.y) : world_position.xz;
	vec2 uv = plane / tile_size;
	vec2 gap = vec2(grout_width / tile_size);
	vec2 stretch = vec2(1.0);
	if (planks) {
		uv.x = uv.x / 6.0 + floor(uv.y) * 0.37;
		gap.x /= 6.0;
		stretch = vec2(6.0, 1.0);
	}
	vec2 cell = floor(uv);
	vec2 inside = fract(uv);
	float shade = hash(cell);
	float checker = planks ? shade : mod(cell.x + cell.y, 2.0);
	vec3 base = mix(color_a, color_b, checker) * (0.94 + 0.12 * shade);

	// Veteado: en tablones, fibras a lo largo; en baldosas, nubes suaves distintas en cada una.
	vec2 grain_uv = planks ? vec2(inside.x * 1.5 + shade * 31.0, inside.y * 14.0 + shade * 17.0) : inside * 3.0 + cell * 5.3;
	float grain = fbm(grain_uv);
	base *= 1.0 + (grain - 0.5) * mottling * 0.5;
	// Suciedad a gran escala, que rompe la repetición de lejos.
	float wear = fbm(plane * 0.35 + 11.0);
	base *= 1.0 - (1.0 - wear) * mottling * 0.22;

	// Distancia al borde más cercano de la baldosa, suavizada para que la junta no parpadee de lejos.
	vec2 edge_distance = min(inside, 1.0 - inside);
	vec2 soft = fwidth(uv) * 1.5;
	vec2 line = 1.0 - smoothstep(gap * 0.5 - soft, gap * 0.5 + soft, edge_distance);
	float fade = clamp(1.0 - max(soft.x, soft.y) * 6.0, 0.0, 1.0);
	float in_grout = max(line.x, line.y) * fade;
	ALBEDO = mix(base, grout, in_grout);
	ROUGHNESS = clamp(mix(surface_roughness + (grain - 0.5) * 0.25 * mottling + (1.0 - wear) * 0.12 * mottling, 0.95, in_grout), 0.04, 1.0);
	SPECULAR = 0.5;

	// Bisel: cerca de la junta la superficie se inclina hacia ella.
	vec2 bevel_width = gap * 0.5 + vec2(0.02) / (tile_size * stretch);
	vec2 slope = (1.0 - smoothstep(vec2(0.0), bevel_width * 2.0, edge_distance)) * sign(inside - 0.5);
	vec3 tilt = (axis_u * slope.x + axis_v * slope.y) * 0.45 * bevel * fade;
	// Un poco de ondulación para que el brillo no sea un espejo perfecto.
	float ripple_x = fbm(plane * 3.0 + 2.0) - 0.5;
	float ripple_y = fbm(plane * 3.0 + 9.0) - 0.5;
	tilt += (axis_u * ripple_x + axis_v * ripple_y) * 0.06 * mottling;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(world_normal + tilt), 0.0)).xyz);
}
