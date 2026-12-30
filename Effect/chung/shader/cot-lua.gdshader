shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột lửa phụt lên từ chân, quầng lửa mỏng quanh gốc và hai vành lan.

group_uniforms Hinh;
uniform float ban_rong : hint_range(12.0, 45.0, 1.0) = 29.0; // Bề rộng
uniform float cao : hint_range(60.0, 200.0, 1.0) = 158.0; // Chiều cao
uniform float than_cot : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân cột
uniform float loi_cot : hint_range(0.0, 3.0, 0.01) = 1.0; // Lõi sáng
uniform float quang_lua : hint_range(0.0, 2.5, 0.01) = 1.0; // Quầng lửa
uniform float vanh_cot : hint_range(0.0, 2.5, 0.01) = 1.0; // Vành lan
uniform float tan_lua : hint_range(0.0, 3.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.90, 0.30, 0.08); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.60, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.74); // Màu sáng
group_uniforms;

float vanh(vec2 p,float y,float R,float day){vec2 q=p-vec2(0.0,y);float d=(length(q*vec2(1.0,2.2))-R)/day;float w=mix(exp(-d*d)+0.22*exp(-abs(d)*0.55),1.0-smoothstep(0.75,1.15,abs(d)),toon);return w*(0.40+0.60*smoothstep(-0.4,0.5,q.y*2.2/R));}
void fragment(){
	vec2 p=diem(UV); float len=-p.y, H=cao*ra(t/0.34), no=ra(t/0.65), tan_=1.0-muot(0.58,1.0,t);
	// quầng lửa mỏng quanh chân cột, thay cho cụm khói
	vec2 e2=(p-vec2(0.0,-16.0-20.0*no))/vec2(mix(20.0,66.0,no),mix(16.0,50.0,no));
	float w1=texture(nhieu,p*0.0034+vec2(hat_giong,t*0.38)).r, w2=texture(nhieu,p*0.0070+vec2(w1*0.25,t*0.75)).r;
	float kh=smoothstep(0.0,1.0,1.0-dot(e2,e2)*0.95+(w1-0.5)*0.9)*(0.18+0.82*smoothstep(0.20,0.90,w2));
	kh*=muot(0.03,0.26,t)*(1.0-muot(0.42,0.94,t+0.10*(1.0-w2)));
	vec4 o=quang(kh*quang_lua,toi,giua,sang,0.52);
	vec2 m=p*vec2(1.0,2.3); float dat=exp(-dot(m,m)/pow(mix(16.0,50.0,no),2.0))*(0.55+0.6*texture(nhieu,m*0.005+hat_giong).r)*tan_*muot(0.0,0.12,t);
	o=tren(quang(dat*0.8,toi,giua,sang,0.42),o);
	// cột: lõi sáng, hai mép trong dần, ngọn tơi ra
	float v=clamp(len/max(H,1.0),-0.2,1.3);
	float s1=texture(nhieu,vec2(p.x*0.0080+hat_giong,len*0.0013+t*0.85)).r, s2=texture(nhieu,vec2(p.x*0.0170-0.3,len*0.0021+t*1.5)).r;
	float be=ban_rong*mix(1.10,0.78,clamp(v,0.0,1.0))*mix(1.0,0.62,muot(0.55,1.0,t));
	float x=(p.x+(s1-0.5)*7.0*v)/be;
	float ngon=1.0-smoothstep(0.52,1.02,v+(0.5-s2)*0.42+x*x*0.10);
	float than=exp(-x*x*1.55)*ngon*smoothstep(-10.0,8.0,len)*tan_;
	float e=than*(0.50+s1*0.42+s2*0.38);
	o=tren(lop(e*0.92*than_cot,toi,giua,sang,0.68),o);
	float loi=loi_cot*mix(exp(-x*x*6.0),smoothstep(0.42,0.50,exp(-x*x*6.0)*(0.75+0.5*s2)*(1.15-v*0.5)),toon)*ngon*smoothstep(-6.0,10.0,len)*(1.0-v*0.45)*tan_*(0.55+0.6*s2); o+=vec4(mix(giua,sang,0.86)*loi*0.22,loi*0.06);
	float hai=exp(-pow(p.x/(be*2.3),2.0))*ngon*smoothstep(-20.0,20.0,len)*tan_; o+=vec4(mix(toi,giua,0.7)*hai*0.16,0.0);
	float u=ra((t-0.05)/0.6);
	float vv=vanh_cot*(vanh(p,-2.0,mix(12.0,56.0,ra(t/0.7)),2.0)*(1.0-muot(0.32,0.88,t))*muot(0.02,0.12,t)+vanh(p,-12.0-48.0*u,mix(16.0,42.0,u),1.9)*(1.0-muot(0.48,0.94,t))*muot(0.08,0.22,t)); vv=min(vv,1.3);
	o=tren(vec4(sang*vv*0.72,vv*0.45),o);
	float th=0.0; for(float i=0.0;i<15.0;i+=1.0){vec2 b=bam(i*2.7+hat_giong*23.0),b2=bam(i*4.9+1.0+hat_giong*9.0);float s0=0.08+b2.x*0.42,s=clamp((t-s0)/(1.0-s0),0.0,1.0);
		th+=step(s0,t)*sin(s*3.1416)*dom(p-vec2((b.x-0.5)*(44.0+92.0*s)+sin(s*6.0+i)*4.0,-12.0-b.y*44.0-82.0*s*(0.4+b2.y)),1.3+b.y);}
	th*=tan_lua; o+=vec4(mix(giua,sang,0.38)*th*0.9,th*0.35);
	COLOR=cuoi(o)*COLOR.a;
}
