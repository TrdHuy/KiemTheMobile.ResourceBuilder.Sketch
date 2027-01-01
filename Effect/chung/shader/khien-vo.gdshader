shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tấm khiên lam có hai vành trăng tím ôm hai bên: lóe nứt, vỡ thành mảnh trong bầu khói tím, còn đốm sáng, rồi tụ lại. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(24.0, 70.0, 1) = 42.0; // Khiên cao
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.95; // Độ rõ của khiên
uniform float vanh_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành tím hai bên
uniform float vet_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Vết nứt lóe
uniform float manh_vo : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh văng xa
uniform float bau_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bầu khói tím
uniform float dom_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.24, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 0.96, 1.0); // Màu sáng
uniform vec3 mau_tim : source_color = vec3(0.56, 0.44, 0.96); // Màu tím
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.60+min_hat(p*2.1+17.0)*0.40;}
// khối sáng và độ phủ của vật cao co_ điểm ảnh, lấy bốn mẫu cho mịn
vec2 lay_vat(vec2 q,float co_){vec2 r=vec2(0.0);float tl=float(textureSize(vat,0).y)/co_;vec2 ts=vec2(textureSize(vat,0));
	for(int i=0;i<9;i++){vec2 w=((q+(vec2(float(i%3),float(i/3))-1.0)*0.22)*tl)/ts+0.5;if(w.x>0.0&&w.x<1.0&&w.y>0.0&&w.y<1.0){vec4 k=texture(vat,w);float a=smoothstep(-0.5,0.5,(k.g-0.5)*48.0/tl);r+=vec2(k.r*a,a)/9.0;}}
	return vec2(r.x/max(r.y,0.01),r.y);}
float khoang(float a,float b,float c,float d){return smoothstep(a,b,t)*(1.0-smoothstep(c,d,t));}
void fragment(){
	vec2 p=diem(UV);float H=cao_vat,r=length(p),R=H*0.49;vec4 o=vec4(0.0);
	float vo=smoothstep(0.22,0.46,t),tu=smoothstep(0.56,0.86,t),nguyen=max(1.0-smoothstep(0.22,0.30,t),tu);
	// bầu khói tím phồng ra khi vỡ
	float Rk=R*mix(1.0,1.22,vo),bk=khoang(0.20,0.34,0.50,0.84)*bau_khoi,e=r/Rk;o=vec4(mix(mau_tim*0.62,mau_tim,smoothstep(0.5,1.0,e)),0.72)*(1.0-smoothstep(0.90,1.04,e))*(0.25+0.55*smoothstep(0.25,0.95,e))*(0.55+0.7*may(p/6.0+vec2(t*3.0,0.0)))*bk;
	// hai vành trăng xoay quanh khiên
	float g=atan(p.y,p.x)+mix(0.0,-1.1,khoang(0.22,0.5,0.66,0.92)),day_=pow(abs(cos(g)),1.3)*H*0.046,d=abs(r-R*0.98)-day_;
	o=tren(vec4(mix(mau_tim,vec3(0.90,0.86,1.0),smoothstep(0.0,-1.6,d)*0.40),0.95)*(1.0-smoothstep(-0.5,0.6,d))*smoothstep(0.35,0.75,abs(cos(g)))*(0.25+0.75*nguyen)*min(vanh_trang,1.0),o);
	o=cong(o,vec4(mau_tim,0.4)*exp(-max(d,0.0)/2.6)*0.30*smoothstep(0.2,0.8,abs(cos(g)))*(0.3+0.7*nguyen)*vanh_trang);
	// khiên: từng mảnh ô đa giác văng ra, tụ lại thì mờ thành rõ
	vec2 q=p;float an=0.0;
	if(t>0.24&&t<0.56){float gan=99.0;vec2 o_=vec2(0.0);for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*3.3+5.0);vec2 c=(z-0.5)*vec2(H*0.72,H*0.92),s=c*(1.0+0.75*vo*manh_vo)+vec2(0.0,3.0*vo*vo);float l=length(p-s);if(l<gan){gan=l;o_=c-s;an=bam(i*7.7+2.0).x;}}q=p+o_;}
	vec2 m=lay_vat(q,H);float con=t<0.56?1.0-smoothstep(an*0.45,an*0.45+0.5,vo):0.0,hien=t<0.24?1.0:max(con,max(0.22*smoothstep(0.50,0.62,t),tu*smoothstep(0.0,0.30,tu-0.45*min_hat(p/3.0))));
	vec3 c=mix(mix(toi,giua,smoothstep(0.10,0.42,m.x)),sang,smoothstep(0.50,0.92,m.x));vec4 kh=vec4(c,0.96)*m.y*do_ro*hien;
	o=tren(net_chung(kh,1.0,1.0,1.0),o); // nét toon và viền chỉ ăn vào khiên
	// vết nứt trắng lóe từ tâm
	float nu=0.0;for(float i=0.0;i<8.0;i+=1.0){vec2 z=bam(i*5.1+3.0);float a=(i+0.7*z.x)*0.785;vec2 u=vec2(cos(a),sin(a));nu=max(nu,(1.0-smoothstep(0.2,1.0,tia_set_d(p,vec2(0.0,-2.0),u*R*(0.75+0.45*z.y),i,4.0))));}
	float kn=khoang(0.10,0.18,0.24,0.34)*vet_nut;o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.9)*(min(nu,1.0)+exp(-r*r/30.0)*0.6)*min(kn,1.3));
	// đốm sáng: văng ra rồi bị hút về
	float f=0.0,h2=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.3+11.0),z2=bam(i*4.7+6.0);float a=z.x*PI2+0.6*vo,x=R*(0.55+0.55*z.y)*mix(0.55,1.0,vo)*mix(1.0,0.86,tu);vec2 w=p-vec2(cos(a),sin(a))*x;float n=0.45+0.55*sin((t*2.0+z2.x)*PI2);f+=exp(-dot(w,w)/(0.5+0.9*z2.y))*n;h2+=exp(-dot(w,w)/9.0)*n;}
	float kd=khoang(0.24,0.36,0.66,0.86)*dom_sang;o=cong(o,vec4(giua,0.5)*min(h2,1.0)*0.35*kd);o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.95)*min(f,1.0)*min(kd,1.4));
	COLOR=cuoi(o)*COLOR.a;
}
