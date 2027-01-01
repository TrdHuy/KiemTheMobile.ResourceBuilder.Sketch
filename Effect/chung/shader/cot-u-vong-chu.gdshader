shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột khí hồng đáy tròn lồng trong thành khí tím, các vòng chữ sáng xoay quanh, tơ lam ở lõi, tia trắng mảnh và bụi bay.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(10.0, 60.0, 1) = 34.0; // Cột rộng
uniform float cao : hint_range(40.0, 190.0, 1) = 150.0; // Cao
uniform float so_chu : hint_range(6.0, 24.0, 1) = 14.0; // Số chữ mỗi vòng
uniform float cot_hong : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột hồng
uniform float thanh_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Thành tím
uniform float vong_chu : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng chữ
uniform float to_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ lam

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.30, 0.12, 0.78); // Màu đậm
uniform vec3 giua : source_color = vec3(0.90, 0.36, 0.84); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 0.92, 1.0); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.18, 0.34, 0.98); // Màu lam
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,46.0);vec4 o=vec4(0.0);float y=clamp(-p.y/cao,-0.5,1.0),n=min_hat(vec2(p.x/2.2,p.y/40.0));
	// thành tím ngoài
	float W=ban_kinh*1.95,day=26.0*sqrt(max(1.0-p.x*p.x/(W*W),0.0)),e1=smoothstep(0.34,0.52,t)*(1.0-smoothstep(0.74,0.92,t)),m=(1.0-smoothstep(W-1.5,W+0.5,abs(p.x)))*(1.0-smoothstep(day-1.0,day+1.0,p.y))*(1.0-smoothstep(0.30,0.72,y));o=vec4(toi,0.72)*m*(0.42+0.55*pow(abs(p.x)/W,3.0)+0.35*exp(-(day-p.y)/7.0))*(0.75+0.35*n)*0.86*e1*thanh_tim;
	// tơ lam ở lõi
	float to=min_hat(vec2(p.x/2.0+may(p/11.0+t*3.0)*9.0,p.y/11.0+t*5.0)),l=exp(-pow(p.x/(ban_kinh*0.85),2.0))*smoothstep(-0.18,0.05,y)*(1.0-smoothstep(0.42,0.66,y));o=cong(o,vec4(mix(mau_lam*0.8,mix(mau_lam,sang,0.45),smoothstep(0.62,0.85,to)),0.80)*l*smoothstep(0.32,0.66,to)*0.95*smoothstep(-0.03,0.08,t)*(1.0-smoothstep(0.80,0.96,t))*to_lam);
	// cột hồng đáy tròn
	float w2=ban_kinh*mix(0.95,1.05,t),d2=15.0*sqrt(max(1.0-p.x*p.x/(w2*w2),0.0)),e2=smoothstep(0.08,0.20,t)*(1.0-smoothstep(0.48,0.82,t)),c=(1.0-smoothstep(w2-1.5,w2+0.5,abs(p.x)))*(1.0-smoothstep(d2-1.0,d2+1.0,p.y))*(1.0-smoothstep(0.40,0.98,y));o=cong(o,vec4(mix(giua,sang,0.55*exp(-pow((y-0.10)/0.20,2.0))),0.72)*c*(0.52+0.50*n+0.30*pow(abs(p.x)/w2,4.0))*0.86*e2*cot_hong);
	// các vòng chữ: ô chữ ghép từ vài nét
	float f=0.0,q0=0.0;for(float i=0.0;i<4.0;i+=1.0){float R=ban_kinh*(i<2.0?1.12:1.42+0.10*(i-2.0)),cy=i==0.0?2.0:(i==1.0?-34.0:(i==2.0?10.0:-58.0*smoothstep(0.3,0.7,t))),ti=smoothstep(0.10+0.08*i,0.24+0.08*i,t);vec2 q=(p-vec2(0.0,cy))/vec2(1.0,0.66);float a=atan(q.y,q.x)+(mod(i,2.0)<1.0?t*2.2:-t*2.2),rr=length(q),g=PI2/so_chu,id=mod(floor(a/g),so_chu),b=(fract(a/g)-0.5)*g*R*max(abs(sin(atan(q.y,q.x))),0.35),v=(rr-R)*0.66;q0+=exp(-pow((rr-R)/3.0,2.0))*ti;
		vec2 c2=vec2(b,v)/vec2(3.4,3.8);if(max(abs(c2.x),abs(c2.y))<1.0){vec2 s=floor((c2+1.0)*2.0),fr=fract((c2+1.0)*2.0)-0.5;float h1=step(0.40,o_bam(vec2(id*5.0+s.x+20.0,s.y+i*9.0+3.0))),h2=step(0.45,o_bam(vec2(id*5.0+s.x+220.0,s.y+i*9.0+3.0)));f+=max(h1*(1.0-smoothstep(0.18,0.36,abs(fr.y))),h2*(1.0-smoothstep(0.18,0.36,abs(fr.x))))*ti*(0.55+0.45*smoothstep(-0.5,0.5,q.y/R));}}
	o=cong(o,vec4(mau_lam,0.6)*min(q0,1.0)*0.46*(1.0-smoothstep(0.76,0.94,t))*vong_chu);o=cong(o,vec4(mix(mau_lam,sang,0.86),0.95)*min(f,1.0)*(1.0-smoothstep(0.76,0.94,t))*vong_chu);
	float x=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong);float u=p.x-(z.x-0.5)*ban_kinh*1.9*(i==3.0?0.0:1.0),s=clamp((t-0.22*i-0.05)/0.36,0.0,1.0);x+=exp(-u*u*2.6)*smoothstep(-cao*0.72,-cao*0.35,p.y)*(1.0-smoothstep(-6.0,14.0,p.y))*sin(s*3.1416);}o=cong(o,vec4(sang,0.95)*min(x,1.0));
	float b=0.0;for(float i=0.0;i<44.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+6.0),z2=bam(i*4.1+4.0);float s=fract(z2.x+t*1.2);b+=dom(p-vec2((z.x-0.5)*ban_kinh*4.2,18.0-cao*0.80*z.y-24.0*s),0.6+0.6*z2.y)*sin(s*3.1416);}o=cong(o,vec4(1.0,0.94,0.90,0.92)*min(b,1.0)*(1.0-smoothstep(0.90,1.0,t))*smoothstep(-0.02,0.1,t));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
