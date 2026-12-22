shader_type spatial;
render_mode unshaded, world_vertex_coords;
uniform float phase = 0.0;
varying flat vec3 tint;

// Use each particle ID to vary the falling speed, drift and color as the ash loops.
void vertex() {
	float seed = float(INSTANCE_ID);
	VERTEX.y += 0.36 + mod(seed*0.61 - phase*(0.12+mod(seed,5.0)*0.038),3.18);
	VERTEX.x += 0.24*sin(phase*0.81 + seed);
	tint = (INSTANCE_ID % 4 == 0) ? vec3(1.0,0.91,0.70) :
		((INSTANCE_ID % 3 == 0) ? vec3(0.97,0.45,0.15) : vec3(0.68,0.55,0.41));
}

// Keep the ash visible independently of the room lights.
void fragment() {
	ALBEDO = tint;
}

