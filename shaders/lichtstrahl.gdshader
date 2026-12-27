// Update 160: Lichtstrahlen fallen schräg durch die Lücken im Blätterdach. Die Fläche dreht sich um die Strahl-Achse zur Kamera.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform vec3 achse = vec3(0.3, 0.9, 0.2);
uniform vec4 farbe : source_color = vec4(1.0, 0.93, 0.7, 1.0);
uniform float hell = 0.0;
const float RAND = 0.834;  // außen ist der Strahl ganz durchsichtig: diese Bildpunkte gar nicht erst zeichnen
varying float nah;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 quer = normalize(cross(achse, CAMERA_POSITION_WORLD - o));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec3 p = o + achse * (VERTEX.y + 0.5) * sy + quer * VERTEX.x * RAND * sx;
	float d = distance(CAMERA_POSITION_WORLD, o);
	nah = smoothstep(3.0, 8.0, d) * (1.0 - smoothstep(26.0, 36.0, d)) * (0.8 + 0.2 * sin(TIME * 0.4 + o.x));
	VERTEX = nah * hell > 0.004 ? (VIEW_MATRIX * vec4(p, 1.0)).xyz : vec3(0.0);  // unsichtbar: keine Fläche
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float s = 1.0 - abs(UV.x - 0.5) * 2.0 * RAND;
	s = floor(s * 6.0) / 6.0;
	ALBEDO = farbe.rgb;
	ALPHA = s * smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.3, UV.y) * nah * hell;
}
