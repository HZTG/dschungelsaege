shader_type spatial;
// Update 132 Blumenwiese: Blütenfarbe je Büschel (INSTANCE_CUSTOM), Halme aus der Vertex-Farbe, wiegt sich im Wind
render_mode cull_disabled, diffuse_lambert, specular_disabled;

varying vec3 farbe;

void vertex() {
	vec3 c = COLOR.a < 0.5 ? INSTANCE_CUSTOM.rgb : COLOR.rgb;
	farbe = pow(c, vec3(2.2)) * mix(0.75, 1.1, clamp(VERTEX.y * 2.2, 0.0, 1.0));
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = VERTEX.y * VERTEX.y;
	VERTEX.x += sin(TIME * 1.5 + o.x * 0.3 + o.z * 0.22) * 0.22 * h;
	VERTEX.z += cos(TIME * 1.1 + o.x * 0.21) * 0.12 * h;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);  // auch Rückseiten bekommen das Licht von oben
	ALBEDO = farbe;
	ROUGHNESS = 1.0;
}
