shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cờ rách mang ấn thú cắm giữa trận, vải lượn theo gió, tua đen quất sang phải. Đất nứt thành hai cụm khe sáng như rễ cây,
// sáng chạy dọc khe, từng chùm tia hắt lên từ miệng khe. Nối vòng được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_lon : hint_range(0.6, 1.5, 0.01) = 1.0; // Cờ lớn
uniform float gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Gió thổi cờ
uniform float an_thu : hint_range(0.0, 1.0, 0.01) = 0.75; // Ấn trên cờ
uniform float khe_rong : hint_range(0.7, 1.4, 0.01) = 1.0; // Khe nứt lan rộng
uniform float khe_day : hint_range(0.0, 2.0, 0.01) = 0.3; // Khe nứt dày
uniform float khe_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Khe nứt sáng
uniform float tia_hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia hắt lên
uniform float suong_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương lục quanh khe

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.12, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.07, 0.66, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(0.72, 1.0, 0.16); // Màu sáng
uniform vec3 mau_co : source_color = vec3(0.22, 0.70, 0.34); // Màu cờ
uniform vec3 mau_tia : source_color = vec3(0.66, 0.72, 0.22); // Màu tia hắt
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}
// s: tọa độ trên tấm vẽ 1536 x 1024; co: số điểm tấm vẽ cho một điểm hình. Trả về sáng tối và khoảng cách tới mép (dương là trong)
vec2 lay_vat(vec2 s,float co){
	const float T=0.51399;vec2 w=(vec2(-10.81,0.29)+s*T)/vec2(768.0,512.0),e=vec2(0.25*co*T)/vec2(768.0,512.0);
	vec4 k=(texture(vat,w+e)+texture(vat,w-e)+texture(vat,w+vec2(e.x,-e.y))+texture(vat,w+vec2(-e.x,e.y)))*0.25;float n=length(max(abs(w-0.5)-0.498,vec2(0.0))*vec2(768.0,512.0));return vec2(k.r,((k.g-0.5)*48.0-n)/(co*T));
}

// một chùm tia hắt từ gốc c theo góc g, loe dần, bên trong có sợi
float chum(vec2 p,vec2 c,float g,float L,float w0,float loe,float i){
	vec2 u=vec2(cos(g),sin(g)),q=p-c;float x=dot(q,u)/L;if(x<0.0||x>1.0)return 0.0;float y=dot(q,vec2(-u.y,u.x))/(w0+loe*x*L);
	float s=0.45+0.95*min_hat(vec2(y*4.5+i*7.0,i*3.0));return exp(-y*y*2.2)*smoothstep(0.0,0.07,x)*pow(1.0-x,1.35)*s;
}
void fragment(){
	vec2 p=diem(UV)+vec2(14.0,5.0),n2=vec2(min_hat(p/3.0),min_hat(p/3.0+40.0))-0.5;float k=t*PI2;vec4 o=vec4(0.0);
	// bóng tối dưới trận
	vec2 d=(p-vec2(14.0,44.0))/vec2(84.0,38.0);float ld=length(d),md=may(p/12.0);o=vec4(toi*0.35,0.72)*(1.0-smoothstep(0.35,1.0,ld+(0.5-md)*0.7))*0.62*min(suong_luc,1.2);
	// hai cụm khe nứt
	vec2 a=vec2(-9.0,37.0),b=vec2(38.0,40.0),pa=(p-a)/khe_rong,pb=(p-b)/khe_rong;vec2 sa=vec2(475.0,268.0)+pa*6.8+n2*5.0,sb=vec2(1095.0,318.0)+pb*7.2+n2*5.0;
	vec2 ka=lay_vat(sa,6.8),kb=lay_vat(sb,7.2);ka.y-=99.0*step(535.0,sa.y)+14.0*smoothstep(800.0,850.0,sa.x);kb.y-=99.0*step(520.0,sb.y)+14.0*smoothstep(900.0,850.0,sb.x);
	float ra_=length(pa*vec2(1.0,1.5)),rb=length(pb*vec2(1.0,1.5)),f=max(ka.y,kb.y)+khe_day*0.75-0.22-0.55*exp(-min(ra_,rb*1.1)/7.0),rr=ka.y>kb.y?ra_:rb*1.25;
	float mach=0.72+0.28*sin(rr*0.17-k*2.0),nh=0.75+0.35*min_hat(p/4.0+9.0),xa=1.0-smoothstep(8.0,56.0,rr);
	float qn=exp(min(f,0.0)/4.6)*(0.35+0.65*xa);o=cong(o,vec4(giua*0.85,0.72)*qn*0.62*nh*(0.7+0.3*mach)*suong_luc);
	float vung=exp(-dot(pa,pa*vec2(1.0,2.2))/900.0)+0.75*exp(-dot(pb,pb*vec2(1.0,2.2))/360.0);o=cong(o,vec4(giua*0.55,0.55)*min(vung,1.0)*smoothstep(0.30,0.75,may(p/vec2(9.0,5.0)+vec2(0.0,3.0)))*0.62*suong_luc);
	float den_=(1.0-smoothstep(-0.2,1.1,-f-0.3)),loi=smoothstep(-0.75,0.35,f);vec4 kh=vec4(toi*0.5,0.88)*den_*0.75;kh=tren(vec4(mix(mix(giua,sang,clamp(0.10+0.72*xa*nh*mach+0.35*smoothstep(0.62,0.85,min_hat(p/2.6+70.0)),0.0,1.0)),vec3(0.96,1.0,0.86),smoothstep(0.80,1.0,xa)*smoothstep(0.0,0.9,f)),0.97)*loi*mach*min(khe_sang,1.25),kh);
	o=tren(net_chung(kh,1.0,1.0,1.0),o);
	// vũng sáng ở các chỗ khe gặp nhau
	float vu=exp(-dot(pa,pa)/20.0)+0.8*exp(-dot(pb,pb)/22.0)+0.7*exp(-dot(pb-vec2(3.0,18.0),pb-vec2(3.0,18.0))/12.0)+0.7*exp(-dot(pa-vec2(-25.0,-10.0),pa-vec2(-25.0,-10.0))/14.0)+0.6*exp(-dot(pa-vec2(-2.0,-25.0),pa-vec2(-2.0,-25.0))/14.0);
	o=cong(o,vec4(mix(giua,sang,0.85),0.85)*min(vu,1.0)*(0.55+0.25*mach)*khe_sang);
	// tia hắt sau cờ: bên trái mờ xanh ô liu, dựng đứng sau vải
	float ta=0.55+0.45*sin(k-0.6),tb=pow(0.5+0.5*sin(k-1.57),1.4),h=0.0;
	h+=chum(p,a+vec2(-24.0,-9.0),-2.30,58.0,1.8,0.10,1.0)*(0.75+0.35*ta)+chum(p,a+vec2(-15.0,-13.0),-2.02,56.0,1.6,0.10,2.0)*0.6*ta+chum(p,a+vec2(-2.0,-24.0),-1.82,74.0,2.4,0.16,3.0)*0.85*(0.45+0.55*ta)+chum(p,a+vec2(9.0,-18.0),-1.60,84.0,2.2,0.10,4.0)*0.55*ta+chum(p,a+vec2(22.0,-16.0),-1.56,82.0,2.6,0.08,5.0)*0.50*tb;
	o=cong(o,vec4(mau_tia,0.6)*min(h,1.0)*0.62*tia_hat);
	// cán cờ và vải
	vec2 q=(p-vec2(-7.0,24.0))/co_lon;float s=clamp(q.x/86.0,0.0,1.1),gi=gio*(sin(s*7.5-k)*4.4+sin(s*15.0-k*2.0+1.0)*1.5)*pow(s,0.85),doc=cos(s*7.5-k);
	vec2 c=vec2(322.0+q.x*11.2+28.0*max(q.x-38.0,0.0)*0.10+gio*sin(s*9.0-k)*9.0*s,975.0+(q.y-gi+3.0*s)*mix(8.2,9.6,s));c.y=c.y<640.0?640.0-(640.0-c.y)*0.62:c.y;const vec2 AN=vec2(622.0,787.0);vec2 ea=(c-AN)*1.36;float ring=1.0-smoothstep(118.0,126.0,length(ea)),vai=1.0-smoothstep(126.0,134.0,length(c-AN));vec2 kc=lay_vat(c,9.6),ke=lay_vat(AN+ea,13.0);kc.x=mix(kc.x,mix(0.66,ke.x,ring),vai);float av=smoothstep(-0.55,0.45,kc.y)*step(540.0,c.y)*step(q.x,90.0);
	float la=smoothstep(0.24,0.42,kc.x),duoi=clamp((c.y-620.0)/350.0,0.0,1.0),goc=exp(-q.x/17.0);
	vec3 mv=mix(mau_co*0.42,mau_co*1.15,0.5+0.5*doc*min(gio,1.0))*(0.72+0.42*smoothstep(0.35,0.62,kc.x));mv=mix(mv,mix(mau_co,sang,0.42)*1.10,0.62*duoi*duoi*(0.35+0.65*goc));mv*=mix(1.0,0.45,smoothstep(0.30,0.95,s))*mix(0.62,1.0,smoothstep(0.0,0.45,duoi+0.25*min_hat(c/90.0)));
	vec3 tua=mix(toi*0.35,toi*1.25,0.5+0.5*doc);mv=mix(tua,mv,max(la,ring*1.0));mv=mix(mv,mix(toi*0.8,mau_co*0.25,0.4),ring*(1.0-la)*an_thu);
	float mo=mix(0.96,0.50,duoi*duoi*smoothstep(0.05,0.50,s));vec4 v=vec4(mv,1.0)*av*mo;
	float can=exp(-pow((q.x+0.6)/1.05,2.0))*smoothstep(-47.0,-44.0,q.y)*(1.0-smoothstep(12.0,15.0,q.y));v=tren(vec4(mix(toi*0.7,sang*0.85,smoothstep(-22.0,10.0,q.y)),0.96)*can,v);
	o=tren(net_chung(v,1.0,1.0,1.0),o);o=cong(o,vec4(mix(mau_co,sang,0.5),0.5)*exp(-length((q-vec2(5.0,-1.0))/vec2(15.0,13.0))*1.5)*0.55*(0.8+0.2*mach)*khe_sang);
	// dải khói mảnh bay từ vải sang phải
	vec2 z=q-vec2(22.0,-4.0);float ky=z.y-(-3.0*sin(z.x*0.075-k)-0.05*z.x),kx=clamp(z.x/62.0,0.0,1.0);o=cong(o,vec4(giua,0.6)*exp(-pow(ky/(1.0+3.4*kx),2.0))*smoothstep(0.0,0.2,kx)*(1.0-smoothstep(0.55,1.0,kx))*(0.3+0.9*min_hat(vec2(z.x/9.0,ky*0.9+5.0)))*0.55*suong_luc);
	// tia hắt trước: cụm khe bên phải bùng mạnh một nhịp
	float h2=0.0;for(float i=0.0;i<5.0;i+=1.0){vec2 w=bam(i*3.3+hat_giong+6.0);h2+=chum(p,b+vec2(-2.0+4.5*i,2.0-1.5*i+(i<1.5?13.0-9.0*i:0.0)),-0.93+0.16*(w.x-0.5),38.0+22.0*w.y,1.5,0.14,i+9.0)*(0.18+0.95*tb*(0.6+0.4*w.x));}
	o=cong(o,vec4(mix(mau_tia,vec3(1.0,1.0,0.86),0.45*tb),0.75)*min(h2,1.0)*0.95*tia_hat);
	float h3=chum(p,a+vec2(27.0,10.0),-1.57,36.0,2.0,0.05,21.0)+0.7*chum(p,a+vec2(33.0,8.0),-1.57,30.0,1.6,0.05,22.0);o=cong(o,vec4(vec3(0.80,0.95,0.80),0.6)*min(h3,1.0)*0.60*tb*tia_hat);
	COLOR=cuoi(o)*COLOR.a;
}
