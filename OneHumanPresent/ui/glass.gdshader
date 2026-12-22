shader_type canvas_item;
render_mode unshaded;

// Darken the edges of the room image behind the HUD.
void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r2 = dot(d,d);
	float dark = 0.36 * smoothstep(0.22,1.95,r2);
	// Anchor grain and scan lines to screen pixels so they stay still during camera moves.
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(0.06711,0.00583))));
	float scan = 0.012 + 0.012 * cos(FRAGCOORD.y * 1.57);
	COLOR = vec4(0.014,0.029,0.039,dark + grain*0.046 + scan);
}

