shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	// Cylinder local +Y is the flashlight end; -Y is the far end.
	float along = clamp((5.0 - local_position.y) / 10.0, 0.0, 1.0);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.8);
	float fade = smoothstep(0.0, 0.13, along) * (1.0 - smoothstep(0.38, 1.0, along));
	float wisps = 0.88 + 0.12 * sin(local_position.y * 3.1 + local_position.x * 2.0 + TIME * 0.35);
	ALBEDO = vec3(1.0, 0.88, 0.69);
	ALPHA = 0.075 * edge * fade * wisps;
}
