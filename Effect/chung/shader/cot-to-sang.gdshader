shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột tơ sáng dựng quanh người, cung khí lấm tấm quét trên đất, các vòng mảnh ôm chéo, khói nhạt dưới chân.
group_uniforms Hinh;
uniform float nua_rong : hint_range(10.0, 60.0, 1) = 25.0; // Cột rộng
uniform float cao : hint_range(30.0, 150.0, 1) = 106.0; // Cột cao
uniform float cot : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột đậm
uniform float cung_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Cung khí đất
uniform float vong_om : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng ôm
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói chân

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.62, 0.22); // Màu cung đất
uniform vec3 giua : source_color = vec3(0.72, 0.70, 0.12); // Màu cột
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.56); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,38.0),d=p/vec2(1.0,0.58);float hien=smoothstep(0.08,0.22,t),tat=1.0-smoothstep(0.70,0.97,t),r=length(d),a=atan(d.y,d.x);vec4 o=vec4(0.0);
	float n1=texture(nhieu,p*0.014+vec2(0.0,t*0.25)).r,n3=min_hat(p/1.4),R=nua_rong*(1.55+0.75*ra(t/0.7));
	// khói và bụi vàng dưới chân
	float k=(1.0-smoothstep(0.2,1.0,r/(nua_rong*2.6)+(0.5-n1)*0.8))*smoothstep(0.24,0.42,t)*(1.0-smoothstep(0.52,0.80,t))*khoi;o=vec4(mix(vec3(0.62),giua,smoothstep(0.36,0.60,t)),0.62)*k*0.62;
	float b=smoothstep(0.66,0.76,n3+0.14*exp(-pow((r-R*1.06)/14.0,2.0)))*exp(-pow((r-R*1.02)/20.0,2.0))*hien*tat;o=cong(o,vec4(giua,0.6)*b*0.72*cung_dat);
	// cung khí quét trên đất
	for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float u=mod(a-i*2.3-t*(3.4+z.x),PI2)/PI2,e=(r-R*(0.90+0.16*z.y))/(1.4+12.0*u),c=exp(-e*e)*smoothstep(0.0,0.04,u)*(1.0-smoothstep(0.14,0.30,u))*(0.45+0.75*n3);o=cong(o,vec4(mix(toi,vec3(0.62,1.0,0.62),0.40*c),0.75)*min(c*1.05,1.0)*hien*tat*cung_dat);}
	// cột: sợi dọc, đậm ở mép, tan ở đỉnh
	float x=p.x/nua_rong,H=cao*ra((t-0.10)/0.45),c=sqrt(max(1.0-x*x,0.0)),so=texture(nhieu,vec2(x*0.62+0.3,0.2+t*0.05)).r*0.6+texture(nhieu,vec2(x*1.7,0.6)).r*0.4,tr=(1.0-smoothstep(0.92,1.04,abs(x)))*smoothstep(-H,-H*0.45,p.y+so*18.0-9.0)*(1.0-smoothstep(c*9.0-2.0,c*9.0+4.0,p.y))*hien*tat;o=tren(vec4(mix(giua*0.92,sang,smoothstep(0.50,0.78,so)*0.62),0.76)*tr*(0.52+0.40*so+0.12*x*x)*cot,o);
	// vòng mảnh ôm chéo
	float v=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+4.0);vec2 q=xoay(i*1.05+0.4+t*0.8)*(p+vec2(0.0,cao*0.50))/vec2(1.0,0.72+0.18*z.x);float R2=nua_rong*(1.15+0.60*ra((t-0.26)/0.4)),e=(length(q)-R2)/0.95,u=0.5+0.5*sin(atan(q.y,q.x)-t*6.0+i*2.0);v+=exp(-e*e)*(0.35+0.65*u);}
	v=min(v*vong_om,1.0)*smoothstep(0.26,0.38,t)*(1.0-smoothstep(0.72,0.97,t));o=cong(o,vec4(mix(giua,sang,0.55),0.8)*v*0.92);
	float f=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.9+2.0);vec2 q=p-vec2((z.x-0.5)*nua_rong*2.4,-cao*(0.05+0.62*z.y));f+=(dom(q,0.8+0.8*z2.x)+0.4*exp(-abs(q.x)*2.0-abs(q.y)*0.35)+0.4*exp(-abs(q.y)*2.0-abs(q.x)*0.35))*smoothstep(0.05+0.1*z2.y,0.13+0.1*z2.y,t)*(1.0-smoothstep(0.28+0.12*z2.y,0.42+0.12*z2.y,t));}
	f=min(f,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*f,f*0.85));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
