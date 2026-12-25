// Duvardaki haritaya eskimiş kâğıt rengi verir; kırmızı işaretler canlı kalır.
shader_type canvas_item;

void fragment() {
	vec3 c = COLOR.rgb;
	float gri = dot(c, vec3(0.3, 0.55, 0.15));
	float canli = smoothstep(0.42, 0.6, c.r - c.g);
	vec3 eski = mix(vec3(gri), c, 0.62);
	eski = (eski * 0.78 + 0.2) * vec3(1.0, 0.89, 0.68);
	COLOR.rgb = mix(eski, c, canli);
}
