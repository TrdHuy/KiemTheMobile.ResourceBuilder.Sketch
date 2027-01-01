shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tinh thể băng ngọc nổ xòe đặc kín, hóa cầu có vành hồng trắng, rồi rã thành vành hạt ngọc loang rộng và tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 92.0, 1) = 64.0; // Loang rộng
uniform float tinh_the : hint_range(0.0, 2.0, 0.01) = 1.0; // Tinh thể
uniform float vanh_hong : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành hồng
uniform float hat_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt ngọc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.52, 0.60); // Màu đậm
uniform vec3 giua : source_color = vec3(0.42, 0.84, 0.92); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 1.0, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.80, 0.52, 0.76); // Màu vành
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,0.86);float r=length(d),a=atan(d.y,d.x),n=min_hat(p/2.2);vec4 o=vec4(0.0);
	// nổ tinh thể: ô vuông chia theo hướng tỏa
	float k=smoothstep(-0.02,0.12,t)*(1.0-smoothstep(0.18,0.34,t)),R=ban_kinh*mix(0.34,1.02,ra(t/0.18)),na=min_hat(vec2(abs(a)*14.0+20.0,r/24.0)),oq=o_bam(floor(xoay(0.5)*p/3.2)+floor(t*12.0)*0.0),y=r/R+(0.5-na)*0.34;o=vec4(mix(toi,giua,na),0.6)*exp(-pow(y/1.0,3.0))*0.55*k*tinh_the;o=cong(o,vec4(mix(giua,sang,smoothstep(0.25,0.8,oq)+0.4*(1.0-y)),0.94)*(1.0-smoothstep(0.80,1.0,y))*smoothstep(0.22,0.62,oq*0.7+na*0.45+0.35*(1.0-y))*k*tinh_the);
	// vành hồng: cầu hồng ngoài và elip trắng trong
	float kv=smoothstep(0.16,0.26,t)*(1.0-smoothstep(0.42,0.56,t)),Rv=ban_kinh*mix(0.52,0.98,ra((t-0.16)/0.26)),rv=length(p);o=cong(o,vec4(mau_hong,0.78)*smoothstep(0.62,0.98,rv/Rv)*(1.0-smoothstep(0.99,1.02,rv/Rv))*0.90*kv*vanh_hong);vec2 e=p/vec2(1.0,0.76);float le=(length(e)-Rv*0.92)/3.6;o=cong(o,vec4(vec3(0.96,0.92,0.96),0.92)*exp(-le*le)*0.90*kv*vanh_hong);
	// hạt ngọc: vành hạt rộng dần
	float f=0.0;vec2 pq=xoay(0.6)*p;vec2 c=floor(pq/2.4),z=vec2(o_bam(c),o_bam(c+37.0));vec2 u=xoay(z.x*6.0)*(pq-(c+0.10+0.80*z)*2.4);float Rh=ban_kinh*mix(0.62,0.76,ra((t-0.2)/0.8)),rh=length(p/vec2(1.0,0.80)),mt=exp(-pow((rh-Rh)/(ban_kinh*0.20),2.0)),kh=smoothstep(0.14,0.28,t)*(1.0-smoothstep(0.58,1.0,t));f=(1.0-smoothstep(0.55,1.05,max(abs(u.x)*0.62,abs(u.y)*1.1)))*step(1.0-mt*mix(1.0,0.72,smoothstep(0.3,0.9,t)),z.x);o=cong(o,vec4(mix(giua,sang,z.y*z.y*(1.0-smoothstep(0.3,0.6,t))),0.92)*f*kh*hat_ngoc);
	float s=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z3=bam(i*2.3+hat_giong);float g=i/30.0*PI2;vec2 w=xoay(z3.x*6.0)*(d-vec2(cos(g),sin(g))*ban_kinh*(0.92+0.1*z3.y));s+=(1.0-smoothstep(0.7,1.1,max(abs(w.x)/2.4,abs(w.y)/1.1)))*step(0.3,z3.x);}o=cong(o,vec4(giua,0.9)*min(s,1.0)*smoothstep(-0.04,0.02,t)*(1.0-smoothstep(0.05,0.12,t))*tinh_the);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
