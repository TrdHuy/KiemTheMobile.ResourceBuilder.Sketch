shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nhiều vành khí to bản như nét cọ chồng lệch nhau, sao trắng tụ vào giữa thành chớp lớn rồi tỏa ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 68.0; // Bán kính vành
uniform float ban_rong : hint_range(3.0, 34.0, 0.5) = 15.0; // Bản rộng
uniform float vanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khí
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp giữa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.08, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.56, 0.26, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 0.92, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.72, 0.28, 0.92); // Màu hồng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.05,0.16,t),tat=1.0-smoothstep(0.58,0.90,t);vec4 o=vec4(0.0);
	for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.3+2.0);float g=i*2.4+t*2.2,tu=smoothstep(0.20,0.62,t);vec2 c=vec2(cos(g),sin(g))*ban_kinh*(0.36*(1.0-tu*0.45)),q=xoay(z.x*3.0+t*1.5)*(p-c)/vec2(1.0,0.80+0.2*z.y);float R=ban_kinh*(0.58+0.20*z2.x)*(1.0-0.10*tu),l=length(q),a=atan(q.y,q.x),so=min_hat(vec2(l/1.5,a*1.4+20.0+i*9.0)),b=smoothstep(R-ban_rong,R-ban_rong*0.6,l)*(1.0-smoothstep(R-1.5,R+1.5,l))*(0.35+0.65*smoothstep(-0.7,0.6,sin(a+z.y*6.0+t*4.0)));o=cong(o,vec4(mix(mix(toi,giua,0.5+0.5*so),mau_hong,i>3.0?0.75:0.1),0.55)*b*(0.55+0.60*so)*0.60*hien*tat*vanh);}
	float f=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float x=mix(mix(0.55,0.42,smoothstep(0.0,0.2,t)),1.05,smoothstep(0.62,0.98,t));vec2 c=(z-0.5)*2.0*ban_kinh*x;f+=sao4(p-c,0.9+0.6*z2.x,6.0+15.0*z2.y*z2.y)*(0.45+0.55*sin(t*14.0+i*2.0))*(0.45+0.85*z2.x);}o=cong(o,vec4(sang,0.92)*clamp(f,0.0,1.0)*0.92*sao*smoothstep(-0.06,0.04,t)*(1.0-smoothstep(0.95,1.05,t)));
	float k=smoothstep(0.34,0.56,t)*(1.0-smoothstep(0.76,0.94,t)),r=length(p),a=atan(p.y,p.x),n=o_bam(vec2(floor(a*11.0)+60.0,3.0));o=cong(o,vec4(giua,0.6)*exp(-r*r/900.0)*0.50*k*chop);o=cong(o,vec4(vec3(1.0),0.98)*min(exp(-r/(5.0+13.0*n*k))*1.8+sao4(p,4.0,18.0),1.0)*k*chop);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
