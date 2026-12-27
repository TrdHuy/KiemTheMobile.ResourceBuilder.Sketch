shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Tranh nhân vật chuyển động. Tọa độ p tính theo px của tranh gốc.
uniform sampler2D than : filter_linear, repeat_disable;
uniform sampler2D ngoc : filter_linear, repeat_disable;
uniform sampler2D nhieu : filter_linear, repeat_disable;
uniform sampler2D than1 : filter_linear, repeat_disable;	// hệ số sóng 1 chu kỳ: cos x, sin x, cos y, sin y
uniform sampler2D than2 : filter_linear, repeat_disable;	// 2 chu kỳ
uniform sampler2D ngoc1 : filter_linear, repeat_disable;
uniform sampler2D ngoc2 : filter_linear, repeat_disable;
uniform vec4 r_khung;	// x, y, rộng, cao
uniform vec4 r_than;	// x0, y0, x1, y1
uniform vec4 r_ngoc;
uniform vec4 r_truong;
uniform vec2 tam;
uniform vec4 song;	// cos, sin của 1 chu kỳ; cos, sin của 2 chu kỳ
uniform float q = 1.0;	// tiến độ đoạn hiện ra, 1 là đoạn lặp
const vec3 MUC = vec3(0.10,0.14,0.19);
varying vec2 p;
void vertex() { p = VERTEX; }
vec2 dich(sampler2D a, sampler2D b, vec2 v) {
	vec2 u = (v-r_truong.xy)/(r_truong.zw-r_truong.xy);
	vec4 m = texture(a,u), n = texture(b,u);
	return vec2(dot(m.xy,song.xy)+dot(n.xy,song.zw), dot(m.zw,song.xy)+dot(n.zw,song.zw));
}
vec4 lay(sampler2D t, vec4 r, vec2 v) {
	vec2 u = (v-r.xy)/(r.zw-r.xy); vec4 c = texture(t,u);
	c.a *= step(0.0,u.x)*step(u.x,1.0)*step(0.0,u.y)*step(u.y,1.0);
	return vec4(c.rgb*c.a,c.a);
}
vec4 tren(vec4 d, vec4 t) { return t+d*(1.0-t.a); }
float ss(float v) { return smoothstep(0.0,1.0,v); }
vec2 anh_guong(vec2 u) { return 1.0-abs(1.0-mod(u,2.0)); }
vec4 muc(float a) { return vec4(MUC*a,a); }
void fragment() {
	vec2 u = dich(than1,than2,p); u = dich(than1,than2,p-u); u = dich(than1,than2,p-u);
	vec4 o = lay(than,r_than,p-u);
	vec2 v = dich(ngoc1,ngoc2,p); v = dich(ngoc1,ngoc2,p-v);
	o = tren(o,lay(ngoc,r_ngoc,p-v));
	if (q < 1.0) {
		vec2 c = p-r_khung.xy;
		vec2 n = texture(nhieu,c/r_khung.zw).rg;
		float cao = clamp((tam.y-p.y)/1500.0,0.0,1.0);
		float lo = ss((q*1.75-0.22-0.38*cao-0.75*(n.x-0.5)-0.2*(n.y-0.5))/0.22);
		float mau = ss((q*1.75-0.62-0.38*cao-0.5*(n.x-0.5))/0.34);
		o = vec4(mix(o.a*MUC+dot(o.rgb,vec3(0.3,0.59,0.11))*0.55,o.rgb,mau),o.a)*lo;
		float len = q*260.0;
		float nk = texture(nhieu,anh_guong((c+vec2(40.0*sin(c.y/170.0+q*5.0),len))/r_khung.zw)).r*0.6
			+texture(nhieu,anh_guong((c+vec2(-50.0*sin(c.y/120.0+q*4.0),len*1.6))/r_khung.zw)).g*0.4;
		float truoc = (cao+0.3*(n.x-0.5)-(q*1.15+0.05))/0.33;
		float khoi = ss((nk-0.40)/0.33)*exp(-truoc*truoc)*exp(-pow(abs(p.x-tam.x)/(215.0+130.0*sin(PI*q)),3.0))
			*max(0.0,sin(PI*min(1.0,q*1.05)))*0.8*(1.0-ss((p.y-1440.0)/90.0))*ss((p.y+100.0+50.0*(n.y-0.5))/190.0);
		o = tren(tren(muc(khoi)*0.8,o),muc(khoi*ss((n.y-0.45)/0.25)*0.55));
		float rr = length(vec2(p.x-tam.x,(p.y-tam.y)/0.17));
		float bk = 390.0*(1.0-pow(1.0-q,2.2))+1.0;
		o = tren(muc(ss((bk+70.0*(n.x-0.5)+34.0*(n.y-0.5)-rr)/46.0)*(0.35+0.65*ss((rr/bk-0.35)/0.6))*(1.0-ss((q-0.5)/0.5))*0.8*ss(q/0.08)),o);
	}
	vec2 e = (p-tam-vec2(0.0,6.0))/vec2(225.0,26.0);
	float bong = exp(-pow(dot(e,e),1.2))*0.42*ss((q-0.25)/0.6);
	o = tren(vec4(MUC*0.6*bong,bong),o);
	COLOR = o*COLOR.a;
}
