shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột vòng khí mờ chồng nhau quanh người, vài vòng lóe trắng, ngoài rìa là các miếng ngọc hoa văn xoay thành vành rồng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 62.0; // Bán kính vòng
uniform float cao : hint_range(40.0, 200.0, 1) = 150.0; // Cột cao
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí
uniform float vong_loe : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng lóe
uniform float mieng_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Miếng ngọc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.24, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.14, 0.58, 0.78); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 1.0); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.24, 0.62, 1.0); // Màu ngọc
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.06,0.20,t),tat=1.0-smoothstep(0.72,0.96,t);vec4 o=vec4(0.0);float v=0.0,m=0.0,s=0.0;
	for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+6.0);float u=(i+0.5)/20.0,cy=(0.5-u)*cao*0.86*mix(1.0,0.82,t),R=ban_kinh*(0.80+0.30*z.x)*(0.90+0.16*t);vec2 q=xoay((z.y-0.5)*0.12)*(p-vec2((z2.x-0.5)*9.0,cy))/vec2(1.0,0.36+0.10*z2.y);float l=length(q)-R,g=0.45+0.55*sin(atan(q.y,q.x)*1.0+z.x*6.0+t*6.0);v+=exp(-pow(l/(1.0+1.6*z2.x),2.0))*g*0.42;m+=exp(-pow(l/10.0,2.0))*0.16;if(mod(i,6.0)==1.0)s+=exp(-pow((length(q)-R)/1.0,2.0))*smoothstep(-0.2,0.9,g);}
	o=vec4(mix(toi,giua,0.45),0.62)*min(m,0.85)*0.80*vong_khi*hien*tat;o=cong(o,vec4(mix(giua,sang,0.15),0.65)*min(v,1.0)*0.72*vong_khi*hien*tat);
	float ts=smoothstep(0.20,0.32,t)*(1.0-smoothstep(0.52,0.70,t));o=cong(o,vec4(sang,0.9)*min(s,1.0)*0.92*vong_loe*ts);
	// miếng ngọc: lúc đầu đứng rời ở hai bên, sau xoay thành vành elip
	float gop=smoothstep(0.42,0.56,t),f=0.0,l2=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 roi=i<6.0?vec2(mod(i,2.0)==0.0?-1.0:1.0,floor(i*0.5)-1.0)*vec2(ban_kinh*1.36,31.0)+vec2(0.0,6.0):vec2((i-7.0)*14.0,cao*0.44);float g=i/9.0*PI2+t*3.0;vec2 vanh=vec2(cos(g)*ban_kinh*1.48,18.0+sin(g)*ban_kinh*0.80);
		vec2 c=mix(roi,vanh,gop),q=(p-c)/1.35/vec2(mix(0.80,1.12,gop*abs(sin(g))),1.0);float k=length(q),a=atan(q.y,q.x),h=exp(-pow((k-8.6-1.4*cos(a*4.0))/0.95,2.0))+0.85*exp(-pow((k-4.4-1.0*cos(a*4.0+3.14))/0.85,2.0))+0.7*exp(-k*k/2.0);float bat=mix(i>5.0?(i==7.0?1.0:0.0):(floor(i*0.5)==1.0?0.0:1.0),1.0,gop);f+=h*bat;l2+=(exp(-abs(q.x+q.y)*0.9-k*0.11)+exp(-abs(q.x-q.y)*0.9-k*0.11))*bat*(1.0-gop);}
	o=cong(o,vec4(mix(mau_ngoc,sang,0.35*(1.0-gop)),0.82)*min(f,1.0)*0.90*mieng_ngoc*hien*tat);o=cong(o,vec4(sang,0.85)*min(l2,1.0)*0.82*ts*mieng_ngoc);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
