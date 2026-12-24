shader_type spatial;
// Material de muebles, personas y herramientas. El color sale del material o, en los modelos fundidos
// en una sola malla, de cada vértice (con el pulido en el alfa).

uniform vec4 albedo : source_color = vec4(1.0);
uniform float gloss : hint_range(0.0, 1.0) = 0.1;
uniform bool painted_vertices = false;

#include "res://assets/shaders/toon_light.gdshaderinc"

void fragment() {
	vec3 color = albedo.rgb;
	float polish = gloss;
	if (painted_vertices) {
		color = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
		polish = COLOR.a;
	}
	// Lo que mira hacia abajo, algo más frío y oscuro: ayuda a leer el volumen.
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	ALBEDO = color * mix(vec3(0.74, 0.72, 0.86), vec3(1.0), smoothstep(0.0, 0.7, up));
	ROUGHNESS = 1.0 - polish;
	SPECULAR = 0.0;
}
