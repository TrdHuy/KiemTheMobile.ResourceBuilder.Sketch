shader_type canvas_item;
render_mode blend_premul_alpha;
// Chữ tài phú: mỗi bậc một hiệu ứng trên chính nét chữ, không khung, không mảng nền. Mỗi người một lệnh vẽ.
// Đơn vị: cỡ chữ là 100, chữ hoa cao khoảng 70. Mọi chuyển động lặp đúng 6 giây.
// Màu vẽ (modulate): r tiến độ xuất hiện, g pha riêng của người, b số bậc / 16, a độ mờ.
// CUSTOM0.w là loại mảnh: 0 chữ, 1 bụi bay lên, 2 sao lóe, 3 hạt tung ra ở nhịp bùng, 4 thân rồng, 5 đầu rồng, 6 khung sét.
// TEXTURE: r khoảng cách tới mép nét, g thứ tự đi bút từ đầu tới cuối chữ, b vị trí dọc viền ngoài của cụm chữ.
uniform sampler2D nhieu : repeat_enable, filter_linear;
uniform vec4 tren[10];       // rgb; a nửa bề rộng chữ
uniform vec4 giua[10];       // rgb; a tung độ chân chữ
uniform vec4 duoi[10];
uniform vec4 vien[10];       // rgb; a bề dày viền
uniform vec4 sang[10];
uniform vec4 bien[10];       // vệt chạy men viền: rgb; a độ sáng thường trực
uniform vec4 chay[10];       // số vệt (âm là hai chiều), số vòng trong 6 giây, độ dài vệt, độ gấp khúc
uniform vec4 than_rong;           // nửa bề ngang đường bay, tung độ lúc bay trên chữ, dài thân, nửa bề dày
const float KY = 6.0;
const float BUNG = 3.0;      // giây Vô Song bùng
const float TREN = 0.72;     // phần vòng bay rồng ở trên chữ, phần còn lại chui sau chữ
varying flat int bac;
varying flat int loai;
varying flat vec4 so;
varying flat vec4 ti;        // x giờ trong vòng lặp, y tiến độ xuất hiện, z nhịp bùng, w độ mờ
varying vec2 cho;
varying float hat;
varying vec3 men;            // khung sét: vị trí dọc khung, khoảng cách ra ngoài, chu vi
varying flat vec4 ro;        // hoành độ đầu rồng, độ hiện trên chữ của đầu, độ lóe cuối vòng, lượt trước/sau

// Đường bay khép kín 3 giây: trái sang phải trên đầu chữ, rồi vòng về sau chữ. z dương là đang ở trước chữ.
vec3 duong(float u) {
	u = fract(u);
	float a = u < TREN ? u / TREN : (u - TREN) / (1.0 - TREN);
	float x = mix(-cos(a * PI), 2.0 * a - 1.0, 0.3) * than_rong.x;
	float s = sin(a * PI);
	return u < TREN ? vec3(x, mix(-15.0, than_rong.y, smoothstep(0.0, 0.62, s)) + 4.5 * s * sin(a * 19.0), s) : vec3(-x, -15.0 + 12.0 * s, -s);
}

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
		p += vec2(so.w * u + 3.0 * sin(TAU * (u + so.x)), -so.z * u) + CUSTOM0.xy * vec2(0.62, 1.35) * so.y * (1.0 - 0.5 * u);   // hạt thuôn theo chiều bay để không lẫn với dấu chữ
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
	ro = vec4(0.0);
	men = CUSTOM1.xyz;
	if (bac == 7) {
		float u = t / 3.0;
		float f = fract(u);
		ro = vec4(duong(u).x, smoothstep(0.02, 0.12, f) * (1.0 - smoothstep(TREN - 0.08, TREN + 0.02, f)), exp(-pow((f - 0.86) / 0.055, 2.0)), 0.0);
		if (loai == 4 || loai == 5) {
			float w = u - (loai == 4 ? 0.02 + so.x * than_rong.z / 560.0 : 0.0);
			vec3 q = duong(w);
			vec2 h = normalize(duong(w + 0.012).xy - duong(w - 0.012).xy + vec2(0.001, 0.0));
			float lat = h.x < 0.0 ? -1.0 : 1.0;      // bay ngược thì lật để bờm luôn ở trên
			hat = smoothstep(-22.0, -48.0, q.y);             // xuống tới thân chữ thì tan, khỏi lộ thành nét nối giữa hai từ
			if (loai == 4) {
				cho = vec2(so.x, so.y * 18.0);
				p = q.xy + vec2(-h.y, h.x) * lat * cho.y;
			} else p = q.xy + h * CUSTOM0.x + vec2(-h.y, h.x) * lat * CUSTOM0.y;
			hat = max(hat, 0.001);
		}
	}
	VERTEX = hat > 0.0 ? p : vec2(0.0);
	COLOR = vec4(1.0);
}

float ngau(float x) { return fract(sin(x * 12.9898) * 4375.5453); }

// Đường gấp khúc của tia sét, đổi dạng 12 lần mỗi giây. u: vị trí dọc đường, n: số đốt. Trả về -1..1.
float gap(float u, float n, float t) {
	float k = u * n;
	float o = floor(t * 12.0 + 0.01) * 7.3;
	return mix(ngau(floor(k) + o), ngau(mod(floor(k) + 1.0, n) + o), fract(k)) * 2.0 - 1.0;
}

// Các vệt đuổi nhau dọc một vòng kín: 1 ở đầu vệt, tắt dần về đuôi.
float duoi_nhau(float u, vec4 c, float t) {
	float ra = 0.0;
	for (float i = 0.0; i < abs(c.x); i++) {
		float dau = t * c.y / KY + i / abs(c.x);
		float s = fract(dau - u) / c.z;
		if (c.x < 0.0) s = min(s, fract(dau + u) / c.z);
		ra = max(ra, 1.0 - s);
	}
	return max(ra, 0.0);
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
		if (bac == 8) r = (abs(cho.x) * 1.5 + abs(cho.y)) * 0.8;     // Chí Tôn: mảnh kim quang hình thoi
		float a = smoothstep(1.0, bac == 8 ? 0.7 : 0.25, r) * hat;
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
	} else if (loai == 6) {     // khung sét rỗng quanh nhãn
		float v = men.y;
		float s = max(duoi_nhau(men.x, vec4(3.0, 4.0, 0.24, 0.0), t), ti.z);
		float lech = 3.6 * gap(men.x, 64.0, t) * smoothstep(0.0, 0.25, s);
		float net = 0.9 + 1.7 * s;
		float w = abs(v - lech);
		float loi = smoothstep(net + 0.9, net - 0.7, w);
		float o = men.x * 26.0;                          // nhánh nhỏ tóe ra ngoài
		float co = step(0.55, ngau(floor(o) + floor(t * 12.0 + 0.01) * 3.1)) * smoothstep(0.25, 0.6, s);
		float cheo = (ngau(floor(o) * 5.7) - 0.5) * 1.6;
		float nhanh = co * smoothstep(1.9, 0.6, abs((fract(o) - 0.5) * men.z / 26.0 - cheo * v) * (1.0 + v / 14.0)) * step(0.0, v) * smoothstep(11.5, 7.0, v);
		loi = max(loi, nhanh);
		float khi = exp(-w / 3.2) * s * 0.7 * smoothstep(-7.0, -4.0, v) * smoothstep(12.0, 8.0, v);
		vec3 c = mix(vec3(1.0, 0.55, 0.08), vec3(1.0, 0.86, 0.36), smoothstep(0.0, 0.5, s));
		c = mix(c, vec3(1.0, 1.0, 0.94), smoothstep(0.55, 0.95, s));
		ra = vec4(0.30, 0.08, 0.0, 1.0) * smoothstep(net + 2.6, net + 0.8, w) * 0.65;       // mép sẫm để thấy cả trên nền sáng
		ra += vec4(1.0, 0.55, 0.12, 0.4) * khi * (1.0 - ra.a);
		ra = mix(ra, vec4(c, 1.0), loi * mix(0.7, 1.0, smoothstep(0.0, 0.3, s))) * clamp(ti.y * 2.0 - 1.0, 0.0, 1.0);
	} else if (loai == 4) {     // thân rồng: lõi vảy vàng, viền sẫm, khí ngọc quanh thân
		float s = cho.x;
		float r = than_rong.w * smoothstep(-0.05, 0.10, s) * (1.0 - 0.72 * s) + 7.0 * smoothstep(0.84, 0.92, s) * (1.0 - smoothstep(0.93, 1.0, s));
		r += cho.y < 0.0 ? 4.5 * (1.0 - s) * (1.0 - fract(s * 13.0)) : 0.0;          // vây lưng
		float w = abs(cho.y);
		float loi = smoothstep(r + 0.9, r - 0.9, w);
		float vien_ = smoothstep(r + 4.2, r + 2.4, w);
		float vay = smoothstep(0.25, 0.5, abs(fract(s * 26.0 + w / 16.0) - 0.5));
		vec3 c = mix(vec3(1.0, 0.72, 0.16), vec3(1.0, 0.98, 0.72), smoothstep(-6.0, 5.0, cho.y));
		c = mix(c, vec3(0.80, 0.42, 0.04), vay * 0.55);
		float khi = exp(-max(w - r, 0.0) / 4.0) * smoothstep(17.5, 11.0, w) * (1.0 - s) * 0.75;
		ra = vec4(vec3(0.35, 1.0, 0.70) * khi, khi * 0.6);
		ra = mix(ra, vec4(0.01, 0.20, 0.16, 1.0), vien_ * 0.9);
		ra = mix(ra, vec4(c, 1.0), loi) * hat * smoothstep(1.0, 0.96, s) * step(0.05, ti.y);
	} else if (loai == 5) {
		vec2 ax = dFdx(UV) / 3.0;        // đầu rồng bị thu nhỏ hơn 3 lần: lấy trung bình 9 điểm cho khỏi lấm tấm
		vec2 ay = dFdy(UV) / 3.0;
		for (int i = 0; i < 9; i++) ra += texture(TEXTURE, UV + ax * float(i % 3 - 1) + ay * float(i / 3 - 1)) / 9.0;
		ra *= hat * step(0.05, ti.y);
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
		vec4 bc = bien[bac];    // vệt sáng chạy men viền: rgb màu, a độ sáng nền
		float dv = duoi_nhau(h.b, chay[bac], t);
		float lv = d + 6.0 - chay[bac].w * gap(h.b, 60.0, t);
		float ria = smoothstep(5.0, 0.5, d);                // mép trong của nét
		vec3 n = texture(nhieu, p / 190.0 + vec2(0.0, t / KY)).rgb;
		if (bac == 0) {         // Siêu Phàm: ánh sáng lướt đều
			float x = mix(-nua - 80.0, nua + 80.0, fract(t / 2.0));
			float s = vet(p, x, 24.0);
			c = mix(c * mix(vec3(1.0), vec3(0.60, 0.67, 0.76), vet(p, x, 62.0)), vec3(1.0), s);   // vùng tối hai bên làm vệt sáng nổi lên
			v = mix(v, vec3(0.55, 0.66, 0.80), s * 0.55);
		} else if (bac == 1) {  // Xuất Trần: nét tan dần thành bụi ở phía trên
			float s = smoothstep(0.50, 0.72, n.g + 0.25 * (y - 0.5));
			c = mix(c, vec3(1.0, 1.0, 0.92), s * 0.85);
			e = vec4(mau, 1.0) * smoothstep(-13.0, 0.0, d) * smoothstep(0.62, 0.78, n.b) * 0.3;
			bc.a = 0.8 * pow(0.5 - 0.5 * cos(TAU * t / 2.0), 2.0);    // viền ngọc sáng dần rồi tắt khi bụi bay lên
		} else if (bac == 2) {  // Lăng Tuyệt: sương giá lan dọc nét rồi rút
			float f = smoothstep(0.0, 3.6, t) * 1.25 - 0.1;
			float k = texture(nhieu, p / 60.0).b;
			float s = smoothstep(f + 0.02, f - 0.10, h.g + (k - 0.5) * 0.25) * (1.0 - smoothstep(4.6, 6.0, t));
			float bien_ = smoothstep(0.10, 0.0, abs(h.g - f)) * step(0.02, t) * (1.0 - smoothstep(3.6, 4.0, t));
			c = mix(c, mix(vec3(0.80, 0.94, 1.0), vec3(1.0), smoothstep(0.42, 0.62, k)), s * 0.92);
			c = mix(c, vec3(1.0), bien_);
			bc.a = smoothstep(f + 0.02, f - 0.06, h.g) * (1.0 - smoothstep(4.6, 6.0, t)) * smoothstep(0.30, 0.55, k);
			dv = bien_ * 0.8;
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
			v = mix(v, vec3(0.27, 0.03, 0.58), clamp(nhay, 0.0, 1.0));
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
			c = mix(c, vec3(0.88, 1.0, 0.95), g * 0.45);
			e = vec4(mau, 1.0) * g * 0.6 * smoothstep(-24.0, -10.0, d);
		} else if (bac == 5) {  // Hỗn Thiên: dải sao xoáy trong lòng chữ
			vec2 q = (p - vec2(0.0, chan - 35.0)) / vec2(150.0, 90.0);
			float a = atan(q.y, q.x) / TAU + 0.35 * length(q) - t / 3.0;
			float dai = 0.5 + 0.5 * sin(TAU * (2.0 * a + (n.r - 0.5) * 0.8));
			vec2 o = (p + vec2(t * 60.0 / KY, 0.0)) / 20.0;       // mỗi ô lưới một ngôi sao, trôi chậm và nhấp nháy
			vec2 so_o = fract(sin(vec2(dot(mod(floor(o), vec2(3.0, 64.0)), vec2(12.7, 31.1)), dot(mod(floor(o), vec2(3.0, 64.0)), vec2(26.9, 18.3)))) * 4375.5);
			float nhay = 0.5 + 0.5 * sin(TAU * (t / 1.5 + so_o.x));
			float ss = smoothstep(0.30, 0.08, length(fract(o) - 0.25 - 0.5 * so_o));
			c = mix(c, vec3(0.72, 0.95, 1.0), smoothstep(0.45, 0.95, dai));
			c = mix(c, vec3(0.50, 0.28, 0.95), smoothstep(0.52, 0.66, n.g) * (1.0 - smoothstep(0.3, 0.7, dai)) * 0.8);
			bc.rgb = mix(bc.rgb, vec3(0.62, 0.35, 1.0), 0.5 + 0.5 * sin(TAU * (h.b * 2.0 - t / 3.0)));
			c = mix(c, vec3(1.0), ss * nhay);
			c = mix(c, vec3(0.62, 0.78, 1.0), ria * 0.4);
		} else if (bac == 6 || bac == 7 || bac == 9) {  // Sồ Phượng, Vô Song: lửa ở mép trên; Tiềm Long: khí rồng
			float dot_ = 0.0;                             // Sồ Phượng: đợt lửa vàng quét từ trái sang phải
			if (bac == 6) {
				float q = (mix(-nua - 50.0, nua + 190.0, fract(t / 3.0)) - p.x) / 50.0;
				dot_ = smoothstep(-0.5, 0.0, q) * exp(-max(q, 0.0));
			}
			if (bac == 7) {        // khí bốc sau lưng rồng
				float q = (ro.x - p.x) / 95.0;
				dot_ = smoothstep(-0.2, 0.15, q) * exp(-max(q, 0.0) * 0.8) * ro.y;
			}
			dv = max(dv, dot_ * 0.85);
			bc.a *= bac == 6 ? 0.5 + 1.2 * smoothstep(0.42, 0.62, n.b) : 1.0 + ro.z;
			float to = bac == 9 ? 0.86 + 0.1 * ti.z : bac == 7 ? 0.80 + 0.45 * dot_ : 0.86 + 0.34 * dot_;
			vec3 w = texture(nhieu, p / 80.0 + vec2(0.0, t * 4.0 / KY)).rgb;
			vec2 gio = (w.rb - 0.5) * vec2(34.0, 14.0);
			float duoi1 = cach(TEXTURE, UV + so.xy * (vec2(0.0, 8.0 * to) + gio * 0.5));
			float duoi2 = cach(TEXTURE, UV + so.xy * (vec2(0.0, 15.0 * to) + gio));
			float ngoai = mix(0.1, 1.0, smoothstep(0.4, 0.66, y));   // lửa bốc ở mép trên, chừa lòng chữ cho dễ đọc
			float luoi = texture(nhieu, vec2(p.x / 85.0, p.y / 150.0 + t * 2.0 / KY * 2.0)).g;
			float l1 = smoothstep(-1.0, 4.0, duoi1) * smoothstep(0.32, 0.44, luoi * to);
			float l2 = smoothstep(-1.0, 4.0, duoi2) * smoothstep(0.44, 0.56, luoi * to);
			float l = max(l1, l2) * (1.0 - trong) * (bac == 9 ? 0.75 : 1.0);
			if (bac == 7) l *= 0.25 + 0.75 * dot_;
			e = vec4(mix(bac == 7 ? mix(vec3(0.20, 0.92, 0.62), vec3(1.0, 0.80, 0.25), smoothstep(0.42, 0.58, w.g)) : mix(giua[bac].rgb, duoi[bac].rgb, 0.35), bac == 9 ? vec3(1.0, 0.90, 0.45) : tren[bac].rgb, l1 * clamp(smoothstep(0.42, 0.62, luoi) + dot_, 0.0, 1.0)), 1.0) * l * ngoai * 0.95;
			if (bac != 6) e += (bac == 9 ? vec4(1.0, 0.50, 0.06, 0.6) : vec4(0.30, 1.0, 0.62, 0.6) * (0.55 + 0.7 * ro.z)) * exp((d + 7.0) / 4.5) * smoothstep(-6.0, -8.5, d) * smoothstep(-22.0, -14.0, d) * (0.55 + 0.45 * ti.z) * (1.0 - e.a);   // ánh nóng sát viền
			if (bac == 6) {
				c = mix(c, duoi[bac].rgb, 0.45 * smoothstep(0.55, 0.36, n.g));
				c = mix(c, vec3(1.0, 0.90, 0.42), dot_);
			} else if (bac == 9) {            // vàng nóng chảy, vệt sáng mạnh, bùng một nhịp
				float nong = texture(nhieu, vec2(p.x / 120.0 + t / KY, p.y / 170.0 - t / KY + n.r * 0.35)).r;
				c = mix(c, vec3(0.96, 0.36, 0.02), smoothstep(0.50, 0.32, nong) * 0.75);
				c = mix(c, vec3(1.0, 0.98, 0.74), smoothstep(0.54, 0.72, nong));
				float s = vet(p, mix(-nua - 60.0, nua + 60.0, clamp((mod(t, 3.0) - 0.6) / 0.8, 0.0, 1.0)), 20.0);
				c = mix(mix(c, vec3(1.0, 0.82, 0.24), min(ti.z * 2.0, 1.0)), vec3(1.0, 0.99, 0.80), max(s, ti.z * ti.z));
				v = mix(v, vec3(0.66, 0.13, 0.0), ti.z * 0.8);
			} else {                // Tiềm Long: vảy rồng, rồng tới đâu vảy sáng tới đó, cuối vòng cả chữ lóe
			vec2 q = p / vec2(20.0, 11.0);                     // vảy lợp: hàng trên đè lên hàng dưới
			float hang = floor(q.y);
			float ox = fract(q.x + 0.5 * mod(hang, 2.0)) - 0.5;
			float oy = fract(q.y);
			float vay = length(vec2(ox * 20.0, oy * 11.0)) / 11.0;
			if (vay > 1.0) vay = length(vec2((0.5 - abs(ox)) * 20.0, (1.0 - oy) * 11.0)) / 11.0;
			float ong = 0.5 + 0.5 * sin(TAU * (p.x / 130.0 + hang * 0.13 - t / 2.0));
			c *= mix(1.08, 0.76, smoothstep(0.62, 1.0, vay));
			c = mix(c, vec3(1.0, 1.0, 0.78), ong * ong * smoothstep(1.0, 0.3, vay) * 0.7);
			c = mix(c, vec3(1.0, 1.0, 0.86), dot_ * mix(0.95, 0.45, smoothstep(0.6, 1.0, vay)));
			c = mix(c, vec3(1.0, 1.0, 0.82), ro.z);
			v = mix(v, vec3(0.0, 0.42, 0.30), max(ro.z, dot_ * 0.6));
			}
			e *= smoothstep(-31.0, -25.0, d);
		} else if (bac == 8) {  // Chí Tôn: kim loại chảy
			float guong = 0.5 + 0.5 * sin(TAU * (y * 1.5 + (n.r - 0.5) * 1.5 + p.x / 260.0 - t / 2.0));
			c = mix(c * vec3(0.98, 0.72, 0.34), vec3(1.0, 0.98, 0.86), smoothstep(0.55, 0.9, guong));
			c = mix(c, vec3(1.0), ria * 0.25 * y);
			v = mix(v, vec3(0.62, 0.05, 0.04), smoothstep(0.55, 0.95, guong) * 0.6);
			bc.rgb = mix(vec3(0.95, 0.16, 0.06), bc.rgb, guong);
			vec2 q = (p - vec2(0.0, chan - 30.0)) * vec2(0.42, 1.0);    // hào quang: tia mảnh và thưa toả từ sau chữ, xoay chậm
			float goc = (atan(q.y, q.x) / TAU + 0.5) * 44.0 + t * 4.0 / KY;
			float k = mod(floor(goc), 44.0);
			float dai = fract(sin(k * 12.99) * 4375.5);
			float tia = smoothstep(0.24, 0.05, abs(fract(goc) - 0.5)) * step(0.30, dai);
			float a = tia * smoothstep(34.0, 44.0, length(q)) * smoothstep(-31.0, -8.0, d) * smoothstep(-5.5, -7.5, d) * (0.65 + 0.35 * sin(TAU * (t / 2.0 + dai * 5.0)));
			e = vec4(mix(vec3(1.0, 0.25, 0.08), vec3(1.0, 0.86, 0.40), step(0.55, dai)), 0.85) * a;
		}
		float moc = clamp((ti.y * 1.2 - h.g) / 0.2, 0.0, 1.0);        // chữ hiện dần theo nét bút
		ra = vec4(v, 1.0) * bo * 0.92;
		float day_v = 1.3 + 1.6 * dv;
		float bv = smoothstep(day_v + px, day_v - px, abs(lv)) * clamp(max(dv * 1.5, bc.a), 0.0, 1.0);
		ra = mix(ra, vec4(mix(bc.rgb, vec3(1.0), smoothstep(0.78, 1.0, dv)), 1.0), bv);
		ra = ra * (1.0 - e.a) + e;
		ra = mix(ra, vec4(c, 1.0), trong) * moc;
	}
	COLOR = ra * ti.w;
}
