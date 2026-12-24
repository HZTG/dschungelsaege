// Update 160, megawelt186: der Mega-Baum als Umriss am Horizont. EIN Netz, ein Material. Farbe je Ecke, Alpha 0 = Harz, das nachts glimmt.
// dunst 1 = fast wie der Himmel, aus 1 = ganz weg (der echte Baum steht schon da). Wolken ziehen quer durch Stamm und Krone.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec4 luft : source_color = vec4(0.7, 0.8, 0.85, 1.0);
uniform float dunst = 0.6;
uniform float tag = 1.0;
uniform float blitz = 0.0;     // Wetterleuchten
uniform float puls = -1.0;     // Regung: helle Welle durchs Harz, 0 = Fuß, 1 = Spitze
uniform float bluete = 0.0;    // er durfte stehen bleiben und blüht
uniform float aus = 0.0;
uniform float hoehe = 172.0;
uniform float wolken = 1.0;    // 0 = keine Nebelbänder (Opas Film: dort ist er zu nah, da sähen sie aus wie Flecken)
uniform float fuss = 0.35;     // so viel mehr Dunst am Fuß
varying vec3 n;
varying vec3 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rausch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	lp = VERTEX;
}

void fragment() {
	if (hash(floor(FRAGCOORD.xy)) < aus) discard;
	float h = lp.y / hoehe;
	float harz = 1.0 - step(0.5, COLOR.a);
	vec3 col = pow(COLOR.rgb, vec3(0.85));
	float laub = smoothstep(0.42, 0.5, h) * (1.0 - harz);
	vec3 bl = mix(vec3(0.95, 0.42, 0.66), vec3(1.0, 0.78, 0.38), step(0.55, hash(floor(lp.xz * 0.16) + floor(lp.y * 0.12))));
	col = mix(col, bl * (0.75 + 0.35 * n.y), laub * bluete * 0.85);
	vec3 c = col * (0.6 + 0.42 * smoothstep(-0.6, 0.8, n.y + 0.4 * n.x)) * mix(0.34, 1.0, tag);
	// Fuß im Dunst, oben klar. Dazu ein, zwei weiche Dunst-Streifen, die langsam wandern
	float d = clamp(dunst + fuss * (1.0 - smoothstep(0.0, 0.3, h)), 0.0, 0.92);
	float y = h + 0.012 * sin(lp.x * 0.05 + TIME * 0.21) + 0.02 * rausch(vec2(lp.x * 0.018 - TIME * 0.03, 3.0));
	float w = rausch(vec2(y * 9.0 + TIME * 0.02, 11.0));  // quer über die ganze Breite, sonst sieht man Flecken statt Dunst
	w = smoothstep(0.45, 0.95, w) * smoothstep(0.3, 0.45, h) * (1.0 - smoothstep(0.7, 0.92, h)) * 0.5 * wolken;
	c = mix(c, luft.rgb, d);
	c = mix(c, luft.rgb * 1.06, w);
	float glimm = mix(1.25, 0.22, tag) * (0.8 + 0.2 * sin(TIME * 0.9 + lp.y * 0.07));
	float band = puls < 0.0 ? 0.0 : exp(-pow((h - puls) * 9.0, 2.0));
	c = mix(c, COLOR.rgb * 1.15, harz * clamp(glimm * (1.0 - 0.45 * dunst) + 1.4 * band, 0.0, 1.0));
	float funke = step(0.86, hash(floor(lp.xy * 0.3) + floor(lp.z * 0.3) * 7.0)) * laub * (1.0 - tag) * (0.55 + 0.45 * sin(TIME * 1.3 + lp.x * 3.0));  // nachts Harz-Lichter in der Krone
	c = mix(c, vec3(1.0, 0.68, 0.28), funke * 0.95);
	c += vec3(0.07, 0.035, 0.1) * (1.0 - tag);
	c += vec3(1.0, 0.72, 0.35) * band * 0.22;
	ALBEDO = c + vec3(0.75, 0.7, 1.0) * blitz * (0.35 + 0.65 * max(n.y, 0.0));
}
