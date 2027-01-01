shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp trắng nhiều cánh bật ra bong bóng lục viền sáng, tia tỏa quanh bóng, tàn vàng rơi thành chùm xuống dưới.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(12.0, 70.0, 1) = 23.0; // Bong bóng rộng
uniform float chop_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp trắng
uniform float bong : hint_range(0.0, 2.0, 0.01) = 1.0; // Bong bóng
uniform float tia_toa : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia tỏa
uniform float tan_roi : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn rơi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.40, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.84, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 0.86); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),s=ra((t-0.12)/0.62),R=ban_kinh*(0.62+0.52*s),tat=1.0-smoothstep(0.62,0.96,t);vec4 o=vec4(0.0);
	float n=min_hat(vec2(abs(a)*15.0+40.0,r/30.0)),q=smoothstep(R*0.9,R*1.05,r)*exp(-max(r-R,0.0)/(R*(0.18+0.36*n)))*(0.35+0.75*smoothstep(0.35,0.70,n));o=vec4(mix(toi,giua,0.55*n),0.72)*q*0.82*smoothstep(0.0,0.10,t)*tat*tia_toa;
	float hb=smoothstep(0.16,0.30,t)*tat,y=r/R;o=cong(o,vec4(mix(toi,giua,0.45),0.62)*(1.0-smoothstep(0.97,1.01,y))*(0.35+0.50*pow(min(y,1.0),3.0))*0.90*hb*bong);o=cong(o,vec4(mix(giua,vec3(0.62,1.0,0.20),0.4),0.90)*(exp(-pow((r-R)/1.3,2.0))+0.30*exp(-pow((r-R+3.0)/2.5,2.0)))*0.95*hb*bong);o=cong(o,vec4(toi,0.6)*exp(-r*r/(R*R*0.8))*0.75*(1.0-smoothstep(0.10,0.30,t)));
	float k=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float g=(i+z.x*0.8)/15.0*PI2,L=ban_kinh*(0.62+0.60*z.y)*mix(0.80,1.15,smoothstep(0.0,0.3,t));vec2 u=vec2(cos(g),sin(g));float x=dot(p,u),w=abs(dot(p,vec2(-u.y,u.x)));k=max(k,(1.0-smoothstep(0.1,1.0,w/(1.9*(1.0-x/L)+0.2)))*step(0.0,x)*step(x,L));}o=tren(vec4(sang,0.96)*min(k+exp(-r*r/36.0),1.0)*smoothstep(-0.04,0.03,t)*(1.0-smoothstep(0.24,0.42,t))*chop_trang,o);o=cong(o,vec4(mix(giua,sang,0.6),0.9)*exp(-r*r/22.0)*(1.0-smoothstep(0.45,0.75,t))*chop_trang);
	float f=0.0;for(float i=0.0;i<44.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+3.0),z2=bam(i*4.1+4.0);float g=1.5708+(z.x-0.5)*(z2.y<0.65?1.7:6.2),s2=ra((t-0.20-0.10*z2.x)/0.62),d1=ban_kinh*(0.15+1.45*z.y)*s2;vec2 u=vec2(cos(g),sin(g)*0.72),c=u*d1+vec2(0.0,5.0*t*t);u=normalize(u);vec2 e=p-c;float x=dot(e,u),w=dot(e,vec2(-u.y,u.x)),L=1.0+6.0*(1.0-smoothstep(0.30,0.70,t));f+=exp(-w*w/0.7)*exp(-x*x/(x<0.0?L*L:1.0))*step(0.001,s2)*(1.0-smoothstep(0.66+0.3*z2.x,0.80+0.2*z2.x,t));}o=cong(o,vec4(mix(vec3(0.62,0.92,0.08),sang,0.30),0.93)*min(f,1.0)*tan_roi);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
