shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Điểm sáng bung thành các chùm vệt lông vũ không đều và những đốm sáng tròn, vệt tan trước, đốm tàn sau.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 100.0, 1) = 50.0; // Bung rộng
uniform float so_chum : hint_range(3.0, 12.0, 1) = 11.0; // Số chùm
uniform float vet_long : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt lông vũ
uniform float dom_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm sáng
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.30, 0.12); // Màu đậm
uniform vec3 giua : source_color = vec3(0.40, 0.78, 0.42); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 1.0, 0.92); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),s=ra((t-0.12)/0.40);vec4 o=vec4(0.0);
	// lõi méo mó
	float n=min_hat(p/4.0+3.0),l=r/(9.0+5.0*smoothstep(0.0,0.14,t))+(0.5-n)*0.6,k=(1.0-smoothstep(0.55,1.0,l))*(1.0-smoothstep(0.16,0.28,t))*smoothstep(-0.03,0.04,t)*loi;o=vec4(toi,0.6)*exp(-r*r/(180.0+500.0*s))*0.85*(1.0-smoothstep(0.34,0.66,t))*loi;
	// chùm vệt: nhiều sợi gần song song, đứt quãng
	float f=0.0,q=0.0;for(float i=0.0;i<so_chum;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float g=(i+z.x*0.7)/so_chum*PI2,L=ban_kinh*(0.45+0.65*z.y)*s;vec2 u=vec2(cos(g),sin(g));float x=dot(p,u),y=dot(p,vec2(-u.y,u.x));if(x<0.0||x>L*1.1)continue;float m=x/max(L,1.0),rong=2.5+14.0*m*(1.3-m)*1.5;for(float j=0.0;j<6.0;j+=1.0){vec2 w=bam(i*9.0+j*2.1+4.0);float e=y-(w.x-0.5)*rong*1.6-(w.y-0.5)*0.12*x;f+=exp(-e*e*1.6)*smoothstep(0.02,0.12,m)*(1.0-smoothstep(0.55+0.45*w.y,0.72+0.45*w.y,m))*(0.30+0.70*smoothstep(0.30,0.62,min_hat(vec2(x/5.0-t*6.0,j*5.0+i*31.0))));}q+=exp(-pow(y/(rong*0.8),2.0))*smoothstep(0.0,0.2,m)*(1.0-smoothstep(0.7,1.1,m));}
	float tv=smoothstep(0.12,0.20,t)*(1.0-smoothstep(0.32,0.56,t));o=cong(o,vec4(mix(toi,giua,0.4),0.6)*min(q,1.0)*0.30*tv*vet_long);f=min(f,1.0);o=cong(o,vec4(mix(giua,sang,smoothstep(0.12,0.60,f)*(1.0-smoothstep(0.38,0.62,t))),0.88)*f*tv*0.94*vet_long);
	for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+1.0),z2=bam(i*4.9+7.0);float g=z.x*PI2;vec2 c=vec2(cos(g),sin(g))*ban_kinh*(0.35+0.80*sqrt(z.y))*(0.15+0.95*ra((t-0.08)/0.62));float d=length(p-c),a=smoothstep(0.10,0.18,t)*(1.0-smoothstep(0.50+0.45*z2.x,0.62+0.38*z2.x,t))*dom_sang,co=0.7+1.0*z2.y;o=cong(o,vec4(giua,0.6)*exp(-d*d/(co*co*7.0))*0.52*a);o=cong(o,vec4(sang,0.95)*dom(p-c,co)*a);}
	o=tren(vec4(mix(sang,vec3(1.0),0.5),0.97)*k,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
