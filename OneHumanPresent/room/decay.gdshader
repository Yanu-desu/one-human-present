shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

uniform sampler2D damage : repeat_enable, filter_linear_mipmap;
uniform vec3 paint : source_color;
uniform int surface_kind; // painted steel, poured concrete, floor, canvas
varying vec2 coord;
varying float height;

// Project wear onto the dominant face so neighboring surfaces share a texture scale.
void vertex() {
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
	coord = n.y > 0.67 ? pos.xz : (n.x > n.z ? pos.zy : pos.xy);
	height = pos.y;
}

// Blend several scales of the damage mask before applying material-specific wear.
void fragment() {
	bool cloth = surface_kind == 3;
	bool concrete = surface_kind == 1 || surface_kind == 2;
	vec2 p = cloth ? UV : coord;
	float scale = concrete ? 0.61 : 1.14;
	vec4 a = texture(damage, p*scale);
	vec4 b = texture(damage, p*scale*vec2(3.9,0.53)+vec2(0.13,0.57));
	vec4 d = texture(damage, p*scale*2.47+vec2(0.22,0.48));
	float relief = a.r*0.49 + b.r*0.29 + d.g*0.22;
	float stain = 1.0 - smoothstep(0.31,0.53,relief);
	float pitting = 1.0 - smoothstep(0.15,0.38,d.g);
	vec2 border = min(UV, 1.0-UV);
	float edge = 1.0 - smoothstep(0.0,0.048,min(border.x,border.y));
	vec3 base = paint;
	float gouge = 0.0;
	if (concrete) {
		// Mineral streaks, exposed cracks and years of damp along the floor.
		float wet = 1.0 - smoothstep(0.06,0.49,height + (a.r-0.5)*0.44);
		float damp = (surface_kind == 2) ? 0.21 : wet*0.78;
		float grime = clamp(stain*0.42 + b.r*0.17 + damp + edge*0.13,0.0,0.93);
		base = mix(base,vec3(0.095,0.065,0.045),grime);
		base *= 0.56 + 0.43*a.r + 0.57*a.g;
		gouge = clamp(1.6*a.a+0.40*d.a+0.43*pitting,0.0,0.87);
	} else {
		// Salt corrosion collects on exposed lips and long streaks of rust.
		float chip = 1.0 - smoothstep(0.21,0.38,relief-edge*0.16);
		float rust = clamp(chip + stain*b.g*0.59 + pitting*0.28,0.0,1.0);
		base = mix(base, mix(vec3(0.093,0.080,0.067),vec3(0.34,0.23,0.17),a.g), rust);
		base *= 0.64 + 0.27*a.r + 0.39*d.g;
		float cut = min(1.0, a.b + d.b*0.72 + edge*d.g*0.42);
		base = mix(base,vec3(0.68,0.68,0.65),cut*0.83);
		gouge = clamp(b.b*0.84+pitting*0.26,0.0,0.91);
		if (cloth) {
			base = mix(paint,base,0.48);
		}
	}
	ALBEDO = base*(1.0-gouge);
	ROUGHNESS = concrete || cloth ? 0.94 : 0.73 + 0.19*stain;
	SPECULAR = concrete ? 0.1 : 0.29;
}

