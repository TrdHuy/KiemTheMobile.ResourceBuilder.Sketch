shader_type canvas_item;
render_mode blend_premul_alpha;
// Chữ tài phú: mỗi bậc một hiệu ứng trên chính nét chữ, không khung, không mảng nền. Mỗi người một lệnh vẽ.
// Đơn vị: cỡ chữ là 100, chữ hoa cao khoảng 70. Mọi chuyển động lặp đúng 6 giây.
// Màu vẽ (modulate): r tiến độ xuất hiện, g pha riêng của người, b số bậc / 16, a độ mờ.
// CUSTOM0.w là loại mảnh: 0 chữ, 1 bụi bay lên, 2 sao lóe, 3 hạt tung ra ở nhịp bùng.
// TEXTURE: r khoảng cách tới mép nét, g thứ tự đi bút từ đầu tới cuối chữ.
uniform sampler2D nhieu : repeat_enable, filter_linear;
uniform vec4 tren[10];       // rgb; a nửa bề rộng chữ
uniform vec4 giua[10];       // rgb; a tung độ chân chữ
uniform vec4 duoi[10];
uniform vec4 vien[10];       // rgb; a bề dày viền
uniform vec4 sang[10];
const float KY = 6.0;
const float BUNG = 3.0;      // giây Vô Song bùng
varying flat int bac;
varying flat int loai;
varying flat vec4 so;
varying flat vec4 ti;        // x giờ trong vòng lặp, y tiến độ xuất hiện, z nhịp bùng, w độ mờ
varying vec2 cho;
varying float hat;

void vertex() {
	bac = int(COLOR.b * 16.0 + 0.5);
	loai = int(CUSTOM0.w + 0.5);
	so = CUSTOM1;
	float t = fract(TIME / KY + COLOR.g) * KY;
	float b = t - BUNG;
	ti = vec4(t, COLOR.r, bac == 9 ? (b < 0.0 ? exp(b * 9.0) : exp(-b * 2.2)) : 0.0, COLOR.a);
	vec2 p = VERTEX;
	hat = 1.0;
	cho = p;
	if (loai == 1) {            // CUSTOM1: lệch giờ, cỡ, tầm bay, trôi ngang
		float u = fract(t / 2.0 + so.x);
		p += vec2(so.w * u + 3.0 * sin(TAU * (u + so.x)), -so.z * u) + CUSTOM0.xy * so.y * (1.0 - 0.55 * u);
		hat = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.55, 1.0, u));
	} else if (loai == 2) {     // CUSTOM1: lệch giờ, cỡ, số tia đôi, lệch góc
		float u = fract(t / 3.0 + so.x) / 0.36;
		hat = u < 1.0 ? sin(u * PI) : 0.0;
		float g = so.w + 0.5 * u;
		p += mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * CUSTOM0.xy * so.y * (0.35 + 0.65 * hat);
	} else if (loai == 3) {     // CUSTOM1: góc, cỡ, tầm xa, lệch giờ
		float u = (b - so.w) / 0.9;
		hat = u > 0.0 && u < 1.0 ? 1.0 - u * u : 0.0;
		p += vec2(cos(so.x), sin(so.x)) * so.z * (1.0 - (1.0 - clamp(u, 0.0, 1.0)) * (1.0 - clamp(u, 0.0, 1.0))) + CUSTOM0.xy * so.y * (1.0 - 0.5 * clamp(u, 0.0, 1.0));
	}
	if (loai > 0) cho = CUSTOM0.xy;
	VERTEX = hat > 0.0 ? p : vec2(0.0);
	COLOR = vec4(1.0);
}

float cach(sampler2D a, vec2 uv) { return (texture(a, uv).r - 0.5) * 64.0; }

// Vệt sáng ngang nghiêng theo dáng chữ, đi từ trái sang phải. x, rong theo đơn vị chữ.
float vet(vec2 p, float x, float rong) { float d = (p.x + p.y * 0.35 - x) / rong; return exp(-d * d); }

void fragment() {
	vec3 mau = sang[bac].rgb;
	vec4 ra = vec4(0.0);
	float t = ti.x;
	if (loai == 1 || loai == 3) {
		float r = length(cho);
		float a = smoothstep(1.0, 0.25, r) * hat;
		ra = vec4(mix(mau, vec3(1.0), smoothstep(0.6, 0.0, r) * 0.7) * a, a * 0.75);
	} else if (loai == 2) {
		vec2 v = abs(cho);
		float tia = max(0.0, 1.0 - length(v)) * max(0.08 / (v.x + 0.03), 0.08 / (v.y + 0.03));
		if (so.z > 2.5) {       // tinh thể sáu cánh
			vec2 w = abs(mat2(vec2(0.5, 0.866), vec2(-0.866, 0.5)) * cho);
			vec2 q = abs(mat2(vec2(0.5, -0.866), vec2(0.866, 0.5)) * cho);
			tia = max(0.0, 1.0 - length(v)) * 0.09 * (1.0 / (v.y + 0.03) + 1.0 / (w.y + 0.03) + 1.0 / (q.y + 0.03)) * 0.7;
		}
		float a = clamp(tia, 0.0, 1.0) * hat;
		ra = vec4(mix(mau, vec3(1.0), a) * a, a * 0.8);
	} else {
		vec2 uv = UV;
		vec2 p = cho;
		float nua = tren[bac].a;
		float chan = giua[bac].a;
		if (bac == 4) {         // nét gợn theo gió
			float g = sin(TAU * (p.x / 150.0 - t / 1.5));
			uv += so.xy * vec2(1.6 * g * (chan - p.y) / 70.0, 2.4 * sin(TAU * (p.x / 190.0 - t / 2.0)));
		}
		vec4 h = texture(TEXTURE, uv);
		float d = (h.r - 0.5) * 64.0;
		float px = max(fwidth(p.y), 0.01);
		float trong = clamp(d / px + 0.5, 0.0, 1.0);
		float bo = clamp((d + vien[bac].a) / px + 0.5, 0.0, 1.0);
		float y = clamp((chan - p.y) / 72.0, 0.0, 1.0);     // 0 chân chữ, 1 đỉnh chữ hoa
		vec3 c = y > 0.5 ? mix(giua[bac].rgb, tren[bac].rgb, y * 2.0 - 1.0) : mix(duoi[bac].rgb, giua[bac].rgb, y * 2.0);
		vec3 v = vien[bac].rgb;
		vec4 e = vec4(0.0);     // phần nằm ngoài nét, vẽ đè lên viền
		float ria = smoothstep(5.0, 0.5, d);                // mép trong của nét
		vec3 n = texture(nhieu, p / 190.0 + vec2(0.0, t / KY)).rgb;
		if (bac == 0) {         // Siêu Phàm: ánh sáng lướt đều
			float s = vet(p, mix(-nua - 60.0, nua + 60.0, fract(t / 2.0)), 26.0);
			c = mix(c, vec3(1.0), s);
			v = mix(v, vec3(0.45, 0.52, 0.6), s * 0.7);
		} else if (bac == 1) {  // Xuất Trần: nét tan dần thành bụi ở phía trên
			float s = smoothstep(0.50, 0.72, n.g + 0.25 * (y - 0.5));
			c = mix(c, vec3(1.0, 1.0, 0.92), s * 0.85);
			e = vec4(mau, 1.0) * smoothstep(-13.0, 0.0, d) * smoothstep(0.62, 0.78, n.b) * 0.3;
		} else if (bac == 2) {  // Lăng Tuyệt: sương giá lan dọc nét rồi rút
			float f = smoothstep(0.0, 3.6, t) * 1.25 - 0.1;
			float k = texture(nhieu, p / 60.0).b;
			float s = smoothstep(f + 0.02, f - 0.10, h.g + (k - 0.5) * 0.25) * (1.0 - smoothstep(4.6, 6.0, t));
			float bien = smoothstep(0.10, 0.0, abs(h.g - f)) * step(0.02, t) * (1.0 - smoothstep(3.6, 4.0, t));
			c = mix(c, mix(vec3(0.80, 0.94, 1.0), vec3(1.0), smoothstep(0.42, 0.62, k)), s * 0.92);
			c = mix(c, vec3(1.0), bien);
			e = vec4(0.86, 0.96, 1.0, 1.0) * s * smoothstep(-7.0 * k - 1.0, 0.0, d) * smoothstep(0.45, 0.60, k) * 0.7;
		} else if (bac == 3) {  // Kinh Thế: tia sét chạy giữa các nét, thỉnh thoảng chớp cả chữ
			float khung = floor(t * 10.0 + 0.01);
			float chop = 0.0;
			for (int i = 0; i < 2; i++) {
				float dot_ = floor(t / 0.6 + float(i) * 0.5);
				float tuoi = fract(t / 0.6 + float(i) * 0.5);
				float r = fract(sin(mod(dot_, 10.0) * 37.7 + float(i) * 11.3) * 4375.5);
				float x0 = mix(-nua, nua - 90.0, r);
				float s = (p.x - x0) / 90.0;
				float mep = smoothstep(0.0, 0.08, s) * smoothstep(1.0, 0.92, s);
				float k = floor(s * 8.0);                       // đường gấp khúc 8 đoạn, đổi hình 10 lần mỗi giây
				vec2 cao = fract(sin(vec2(k, k + 1.0) * 12.99 + khung * 7.31 + r * 40.0) * 4375.5) * 46.0 - 23.0;
				float ys = chan - 36.0 + (r - 0.5) * 24.0 + mix(cao.x, cao.y, fract(s * 8.0));
				float doc = (cao.y - cao.x) * 8.0 / 90.0;
				float q = abs(p.y - ys) / sqrt(1.0 + doc * doc);
				float sac = (1.0 - smoothstep(0.35, 0.7, tuoi));
				chop += sac * mep * (smoothstep(5.5, 2.0, q) + 0.4 * exp(-q / 6.0));
			}
			float nhay = exp(-6.0 * fract(t / 3.0) * 3.0) + 0.7 * exp(-6.0 * abs(fract(t / 3.0) * 3.0 - 0.22));
			c = mix(c, vec3(1.0, 0.97, 1.0), clamp(nhay + chop, 0.0, 1.0));
			v = mix(v, vec3(0.62, 0.36, 1.0), clamp(nhay, 0.0, 1.0) * 0.45);
			e = vec4(mix(vec3(0.75, 0.5, 1.0), vec3(1.0), clamp(chop, 0.0, 1.0)), 1.0) * clamp(chop, 0.0, 1.0) * smoothstep(-26.0, -14.0, d);
		} else if (bac == 4) {  // Ngự Không: vệt gió cuốn qua chữ
			float g = 0.0;
			for (int i = 0; i < 3; i++) {
				float u = fract(t / 2.0 + float(i) * 0.37);
				float x = mix(-nua - 20.0, nua + 130.0, u);
				float yy = chan - 14.0 - 24.0 * float(i) + 12.0 * sin(p.x / 34.0 + float(i) * 2.0);
				float duoi_ = (x - p.x) / 110.0;
				g = max(g, smoothstep(8.0, 3.0, abs(p.y - yy) / (0.35 + 0.65 * (1.0 - clamp(duoi_, 0.0, 1.0)))) * smoothstep(0.0, 0.12, duoi_) * (1.0 - smoothstep(0.2, 1.0, duoi_)));
			}
			c = mix(c, vec3(1.0), g * 0.95);
			e = vec4(mau, 1.0) * g * 0.9 * smoothstep(-24.0, -10.0, d);
		} else if (bac == 5) {  // Hỗn Thiên: dải sao xoáy trong lòng chữ
			vec2 q = (p - vec2(0.0, chan - 35.0)) / vec2(150.0, 90.0);
			float a = atan(q.y, q.x) / TAU + 0.35 * length(q) - t / 3.0;
			float dai = 0.5 + 0.5 * sin(TAU * (2.0 * a + (n.r - 0.5) * 0.8));
			vec2 o = (p + vec2(t * 60.0 / KY, 0.0)) / 20.0;       // mỗi ô lưới một ngôi sao, trôi chậm và nhấp nháy
			vec2 so_o = fract(sin(vec2(dot(mod(floor(o), vec2(3.0, 64.0)), vec2(12.7, 31.1)), dot(mod(floor(o), vec2(3.0, 64.0)), vec2(26.9, 18.3)))) * 4375.5);
			float nhay = 0.5 + 0.5 * sin(TAU * (t / 1.5 + so_o.x));
			float ss = smoothstep(0.30, 0.08, length(fract(o) - 0.25 - 0.5 * so_o));
			c = mix(c, vec3(0.93, 0.55, 1.0), smoothstep(0.2, 0.9, dai));
			c = mix(c, vec3(0.55, 0.85, 1.0), smoothstep(0.55, 0.75, n.g) * 0.6);
			c = mix(c, vec3(1.0), ss * nhay);
			c = mix(c, vec3(0.80, 0.77, 1.0), ria * 0.6);
		} else if (bac == 6 || bac == 9) {  // Sồ Phượng, Vô Song: lửa ở mép trên
			float to = bac == 9 ? 0.95 + 0.15 * ti.z : 1.0;
			vec3 w = texture(nhieu, p / 80.0 + vec2(0.0, t * 4.0 / KY)).rgb;
			vec2 gio = (w.rb - 0.5) * vec2(34.0, 22.0);
			float duoi1 = cach(TEXTURE, UV + so.xy * (vec2(0.0, 8.0 * to) + gio * 0.5));
			float duoi2 = cach(TEXTURE, UV + so.xy * (vec2(0.0, 18.0 * to) + gio));
			float ngoai = mix(0.1, 1.0, smoothstep(0.4, 0.66, y));   // lửa bốc ở mép trên, chừa lòng chữ cho dễ đọc
			float luoi = texture(nhieu, vec2(p.x / 85.0, p.y / 150.0 + t * 2.0 / KY * 2.0)).g;
			float l1 = smoothstep(-1.0, 4.0, duoi1) * smoothstep(0.32, 0.44, luoi * to);
			float l2 = smoothstep(-1.0, 4.0, duoi2) * smoothstep(0.44, 0.56, luoi * to);
			float l = max(l1, l2) * (1.0 - trong);
			e = vec4(mix(mix(giua[bac].rgb, duoi[bac].rgb, 0.35), tren[bac].rgb, l1 * smoothstep(0.42, 0.62, luoi)), 1.0) * l * ngoai * 0.95;
			if (bac == 6) {     // ánh cánh phượng: chùm lông xòe quét qua
				float x = mix(-nua - 90.0, nua + 120.0, fract(t / 3.0) * 1.6);
				vec2 q = p - vec2(x, chan + 34.0);
				float goc = atan(-q.y, -q.x);
				float r = length(q);
				float long_ = 0.5 + 0.5 * cos(goc * 11.0 + r / 30.0);
				float s = smoothstep(150.0, 90.0, r) * smoothstep(0.1, 0.5, goc) * smoothstep(2.3, 1.7, goc) * long_ * long_;
				c = mix(c, vec3(1.0, 0.97, 0.72), s);
				c = mix(c, duoi[bac].rgb, 0.45 * smoothstep(0.55, 0.36, n.g) * (1.0 - s));
			} else {            // vàng nóng chảy, vệt sáng mạnh, bùng một nhịp
				float chay = texture(nhieu, vec2(p.x / 120.0 + t / KY, p.y / 170.0 - t / KY + n.r * 0.35)).r;
				c = mix(c, vec3(0.80, 0.20, 0.02), smoothstep(0.50, 0.32, chay) * 0.75);
				c = mix(c, vec3(1.0, 0.98, 0.74), smoothstep(0.54, 0.72, chay));
				float s = vet(p, mix(-nua - 60.0, nua + 60.0, clamp((mod(t, 3.0) - 0.6) / 0.8, 0.0, 1.0)), 20.0);
				c = mix(mix(c, vec3(1.0, 0.82, 0.24), min(ti.z * 2.0, 1.0)), vec3(1.0, 0.99, 0.80), max(s, ti.z * ti.z));
				v = mix(v, vec3(0.92, 0.28, 0.01), ti.z * 0.75);
			}
		} else if (bac == 7) {  // Tiềm Long: vảy rồng, rồng ánh sáng bơi theo nét bút
			vec2 q = p / vec2(20.0, 11.0);                     // vảy lợp: hàng trên đè lên hàng dưới
			float hang = floor(q.y);
			float ox = fract(q.x + 0.5 * mod(hang, 2.0)) - 0.5;
			float oy = fract(q.y);
			float vay = length(vec2(ox * 20.0, oy * 11.0)) / 11.0;
			if (vay > 1.0) vay = length(vec2((0.5 - abs(ox)) * 20.0, (1.0 - oy) * 11.0)) / 11.0;
			float ong = 0.5 + 0.5 * sin(TAU * (p.x / 130.0 + hang * 0.13 - t / 2.0));
			c *= mix(1.10, 0.62, smoothstep(0.62, 1.0, vay));
			c = mix(c, vec3(1.0, 1.0, 0.78), ong * ong * smoothstep(1.0, 0.3, vay) * 0.7);
			float dau = fract(t / 3.0) * 1.45 - 0.05;
			float s = (dau - h.g) / 0.30;
			float than = step(0.0, s) * (1.0 - smoothstep(0.5, 1.0, s));
			float nga = smoothstep(9.0, 3.0, abs(d - 6.0 - 3.0 * sin(s * 22.0)));
			c = mix(c, vec3(0.02, 0.62, 0.50), step(0.0, s) * (1.0 - smoothstep(0.7, 1.3, s)) * 0.9);
			c = mix(c, vec3(1.0), than * max(nga, smoothstep(0.16, 0.0, s)));
			e = vec4(0.55, 1.0, 0.85, 1.0) * smoothstep(0.14, 0.0, abs(s)) * smoothstep(-14.0, 0.0, d) * 0.8;
		} else if (bac == 8) {  // Chí Tôn: kim loại chảy
			float guong = 0.5 + 0.5 * sin(TAU * (y * 1.5 + (n.r - 0.5) * 1.5 + p.x / 260.0 - t / 2.0));
			c = mix(c * vec3(0.86, 0.72, 0.50), vec3(1.0), smoothstep(0.35, 0.75, guong));
			c = mix(c, vec3(1.0), ria * 0.5 * y);
			v = mix(v, vec3(0.93, 0.22, 0.13), smoothstep(0.55, 0.95, guong) * 0.8);
		}
		float moc = clamp((ti.y * 1.2 - h.g) / 0.2, 0.0, 1.0);        // chữ hiện dần theo nét bút
		ra = vec4(v, 1.0) * bo * 0.92;
		ra = ra * (1.0 - e.a) + e;
		ra = mix(ra, vec4(c, 1.0), trong) * moc;
	}
	COLOR = ra * ti.w;
}
