// Oda görselinde seçilen eşyanın kenarını altın renkle çizer.
// maske: hangi pikselin hangi eşyaya ait olduğunu söyleyen renkli resim (oda_maske.png).
shader_type canvas_item;

uniform sampler2D maske : filter_linear;
uniform vec3 uzerinde = vec3(-9.0);   // farenin üstünde olduğu eşya
uniform vec3 sirada = vec3(-9.0);     // sıradaki adımın eşyası
uniform vec3 sirada2 = vec3(-9.0);    // aynı adımın ikinci eşyası (dolap + bavul)

float payi(vec2 uv, vec3 renk) {
	return 1.0 - smoothstep(0.2, 0.6, distance(texture(maske, uv).rgb, renk));
}

float cevre(vec2 uv, vec3 renk, float ic) {
	float en = 0.0;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * TAU / 12.0;
		vec2 yon = vec2(cos(a) * 0.5625, sin(a));
		en = max(en, payi(uv + yon * 0.0055, renk));
		en = max(en, payi(uv + yon * 0.0105, renk) * 0.45);
	}
	return max(en - ic, 0.0);
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec3 altin = vec3(1.0, 0.82, 0.45);
	float u = payi(UV, uzerinde);
	c *= 1.0 + 0.22 * u;
	c = mix(c, altin, cevre(UV, uzerinde, u) * 0.95);
	float nefes = 0.58 + 0.32 * sin(TIME * 3.2);
	float s = payi(UV, sirada);
	float s2 = payi(UV, sirada2);
	c *= 1.0 + 0.10 * nefes * max(s, s2);
	c = mix(c, altin, max(cevre(UV, sirada, s), cevre(UV, sirada2, s2)) * nefes);
	COLOR = vec4(c, 1.0);
}
