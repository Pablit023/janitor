// Luz de dibujo animado, común a todo lo que se ve: dos tonos con el corte suave, sin brillos de
// plástico y con las sombras del color del ambiente. Quien lo incluya puede definir TOON_SURFACE
// (suelos y paredes: un solo tono, para que las lámparas no dibujen anillos).

void light() {
	float facing = dot(NORMAL, LIGHT);
#ifdef TOON_SURFACE
	float lit = smoothstep(0.0, 0.55, facing);
#else
	float lit = smoothstep(-0.04, 0.14, facing) * 0.68 + smoothstep(0.38, 0.6, facing) * 0.32;
#endif
	vec3 arriving = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += arriving * lit;
#ifndef TOON_SURFACE
	// Un reflejo pequeño y recortado en lo pulido, y un filo de luz en el contorno.
	float polish_amount = 1.0 - ROUGHNESS;
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(12.0, 140.0, polish_amount));
	SPECULAR_LIGHT += arriving * smoothstep(0.45, 0.6, shine) * polish_amount * 0.45;
	float rim = smoothstep(0.62, 0.8, 1.0 - max(dot(NORMAL, VIEW), 0.0));
	DIFFUSE_LIGHT += arriving * rim * lit * 0.3;
#endif
}
