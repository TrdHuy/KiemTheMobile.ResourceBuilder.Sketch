shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp trắng nhiều cánh trên đĩa bụi vàng, đĩa khí cam loang rộng, khói cuộn bốc phía sau.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 130.0, 1) = 80.0; // Đĩa rộng
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp trắng
uniform float bui_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi vàng
uniform float dia_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa khí
uniform float khoi_boc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói bốc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.24, 0.08); // Màu đĩa
uniform vec3 giua : source_color = vec3(0.96, 0.64, 0.14); // Màu bụi
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.90); // Màu sáng
uniform vec3 mau_khoi : source_color = vec3(0.80, 0.62, 0.50); // Màu khói
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,28.0),d=p/vec2(1.0,0.64);float r=length(d),het=1.0-smoothstep(0.62,0.99,t);vec4 o=vec4(0.0);
	float R=ban_kinh*(0.80+0.20*ra(t/0.5)),n=may(p/13.0+vec2(0.0,t*3.0)),hd=min_hat(d/1.3),x=r/R+(0.5-n)*0.06;
	o=vec4(toi,0.72)*(1.0-smoothstep(0.86,1.02,x))*(0.34+0.30*smoothstep(0.62,0.90,x))*mix(0.55,1.0,smoothstep(0.0,0.35,t))*(1.0-smoothstep(0.45,0.95,t))*dia_khi;
	float Rv=ban_kinh*(0.46+0.28*ra(t/0.42)),v=(1.0-smoothstep(0.86,1.06,r/Rv+(hd-0.5)*0.22))*(0.35+0.65*smoothstep(0.35,0.90,r/Rv))*smoothstep(0.24,0.62,hd)*(1.0-smoothstep(0.24,0.55,t));o=cong(o,vec4(mix(toi*1.2,giua,hd),0.75)*v*bui_vang);
	// khói cuộn: các lớp mờ xoắn nhau, bốc lên và tách hai bên
	float kh=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);vec2 q=p+vec2((z.x-0.5)*ban_kinh*(0.55+1.2*t),ban_kinh*(0.34+0.42*ra(t/0.7)+0.20*z.y));float nn=may(q/15.0+vec2(i*7.0,t*2.6)),l=length(q/vec2(1.15,0.85))/(ban_kinh*(0.40+0.20*t))+(0.5-nn)*1.0;kh+=(1.0-smoothstep(0.35,1.0,l))*(0.30+1.0*pow(abs(sin(nn*13.0+i)),2.0)*0.6);}
	o=cong(o,vec4(mix(mau_khoi*1.1,mix(mau_khoi,toi,0.55),smoothstep(0.15,0.6,t)),0.55)*min(kh*0.55,0.9)*smoothstep(-0.04,0.10,t)*het*khoi_boc);
	float f=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+6.0);vec2 c=vec2((z.x-0.5)*ban_kinh*(0.8+1.1*t),(z.y-0.62)*ban_kinh*(0.7+1.2*t));f+=dom(p-c,0.8+0.5*z2.x)*smoothstep(0.02,0.12,t)*(1.0-smoothstep(0.24+0.2*z2.y,0.42+0.2*z2.y,t));}
	o=cong(o,vec4(sang,0.9)*min(f,1.0)*bui_vang);
	vec2 q=p+vec2(0.0,8.0);float a=atan(q.y,q.x),l=length(q),k=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong);float g=(i+z.x*0.7)/13.0*PI2,L=ban_kinh*(0.42+0.50*z.y),u=dot(q,vec2(cos(g),sin(g))),w=abs(dot(q,vec2(-sin(g),cos(g))));k=max(k,(1.0-smoothstep(0.0,2.6*(1.0-u/L)+0.3,w))*step(0.0,u)*step(u,L));}
	k=min(k+exp(-l*l/42.0)*1.4,1.0)*(1.0-smoothstep(0.08,0.22,t))*chop;o=tren(vec4(sang,0.95)*k,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
