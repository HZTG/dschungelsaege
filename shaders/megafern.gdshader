// Update 160: der Mega-Baum als Umriss in der Ferne, je näher desto klarer (dunst 1 = fast wie der Himmel). blitz: Wetterleuchten.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec4 farbe : source_color = vec4(0.5, 0.3, 0.6, 1.0);
uniform vec4 luft : source_color = vec4(0.7, 0.8, 0.85, 1.0);
uniform float dunst = 0.6;
uniform float tag = 1.0;
uniform float blitz = 0.0;
varying vec3 n;
void vertex() { n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 c = farbe.rgb * (0.62 + 0.38 * smoothstep(-0.6, 0.8, n.y + 0.4 * n.x)) * mix(0.3, 1.0, tag);
	ALBEDO = mix(c, luft.rgb, dunst) + vec3(0.75, 0.7, 1.0) * blitz * (0.35 + 0.65 * max(n.y, 0.0));
}
