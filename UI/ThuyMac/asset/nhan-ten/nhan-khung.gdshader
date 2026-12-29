shader_type canvas_item;
// Khung nhãn có vệt sáng hoặc viền thở, dùng chung một material; khung đứng yên không qua shader này. Mỗi khung gửi tham số qua màu vẽ (modulate):
// r = số bậc / 32, g = pha của vệt sáng, a = độ mờ. Bậc 0 là đứng yên.
// Chỉ lấy mẫu một lần, không đọc màn hình.
uniform vec4 sang[32];   // rgb màu sáng, a độ mạnh của vệt sáng
uniform vec4 nhip[32];   // x số vòng mỗi giây, y độ thở của viền
uniform float dai = 420.0;   // quãng giữa hai vệt sáng, px trên canvas
varying flat vec4 mau;
varying flat vec2 muc;
varying float pha;
varying float mo;

void vertex() {
	int i = clamp(int(COLOR.r * 32.0 + 0.5), 0, 31);
	mau = sang[i];
	muc = nhip[i].xy;
	pha = (VERTEX.x + VERTEX.y * 0.45) / dai + COLOR.g;
	mo = COLOR.a;
	COLOR = vec4(1.0);
}

void fragment() {
	vec4 t = COLOR;
	float vet = max(0.0, 1.0 - abs(fract(pha - TIME * muc.x) - 0.5) * 9.0);
	if (vet > 0.0 && t.a >= 0.7) {      // ngoài vệt sáng thì khỏi tính
		float kim = smoothstep(0.35, 0.8, max(t.r, max(t.g, t.b)));
		t.rgb += mau.rgb * (1.0 - 0.7 * t.rgb) * (mau.a * vet * vet * (0.1 + kim));
	}
	// Quầng sáng nướng sẵn là phần nửa trong suốt: cho nó thở và lung linh nhẹ, thân khung đứng yên.
	if (t.a < 1.0) {
		float song = 0.5 + 0.3 * sin((TIME * muc.x + pha * 0.15) * TAU) + 0.2 * sin((TIME * muc.x * 3.0 + pha * 2.0) * TAU);
		t.a *= 1.0 - muc.y * song * clamp(4.0 * t.a * (1.0 - t.a), 0.0, 1.0);
	}
	COLOR = vec4(t.rgb, t.a * mo);
}
