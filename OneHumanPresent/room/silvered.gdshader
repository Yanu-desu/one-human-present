shader_type spatial;
render_mode unshaded;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying vec3 position;

// Keep the smear pattern fixed to the pane in world space.
void vertex() {
	position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec3 eye = normalize(CAMERA_POSITION_WORLD-position);
	vec2 p = position.xy;
	vec4 smears = texture(wear,p*vec2(0.31,0.67)+vec2(0.15,0.52));
	// Shift the reflected light with the camera while the surface marks stay put.
	vec2 ghost = p-eye.xy/max(eye.z,0.3)*1.80;
	float top = exp(-70.0*abs(ghost.y-2.19)) * (1.0-smoothstep(0.49,0.95,abs(ghost.x)));
	float edge = 1.0-smoothstep(0.0,0.27,min(1.54-abs(p.x),min(p.y-0.83,2.04-p.y)));
	float x = abs(p.x+0.25*eye.x+0.16*eye.y);
	float smear = 0.3*smears.b+0.4*smears.r+0.3*smears.g;
	float falloff = 0.11 + smoothstep(0.4,1.82,x)*1.32+0.66*edge;
	vec3 mirror = vec3(0.021,0.027,0.032);
	mirror += vec3(0.021,0.027,0.032)*falloff*smear;
	mirror += vec3(0.087,0.094,0.102)*top;
	ALBEDO = mirror;
}

