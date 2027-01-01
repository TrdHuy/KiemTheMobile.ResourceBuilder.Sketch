shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Phi châm lục từ bốn phía lao về tâm kéo vệt hạt, chạm nhau bung chùm tia chói rồi tan thành cụm khói nhỏ.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 96.0, 1) = 96.0; // Vòng xuất phát
uniform float so_kim : hint_range(5.0, 18.0, 1) = 11.0; // Số châm
uniform float cham : hint_range(0.0, 2.0, 0.01) = 1.0; // Châm bay
uniform float chum_tia : hint_range(0.0, 2.0, 0.01) = 1.0; // Chùm tia
uniform float khoi_tan : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói tan

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.44, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.36, 0.94, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 1.0, 0.86); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x);vec4 o=vec4(0.0);
	for(float i=0.0;i<18.0;i+=1.0){if(i>=so_kim)break;vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.3+2.0);float g=(i+(z.x-0.5)*0.8)/so_kim*PI2,s=clamp((t-0.06-0.10*z2.x)/0.40,0.0,1.0),x0=ban_kinh*(0.98-0.22*z.y)*(1.0-s*s);vec2 u=vec2(cos(g),sin(g));float x=dot(p,u)-x0,w=dot(p,vec2(-u.y,u.x)),h=smoothstep(0.0,0.12,s)*(1.0-smoothstep(0.90,1.0,s)),n=min_hat(vec2(x/1.6+i*9.0,w/1.0+20.0)),Lv=ban_kinh*0.62*s;
		o=cong(o,vec4(giua,0.82)*exp(-w*w/3.2)*step(0.0,x)*(1.0-smoothstep(Lv*0.5,Lv+0.1,x))*smoothstep(0.36,0.66,n)*0.92*h*cham);o=cong(o,vec4(mix(toi,giua,0.5),0.5)*exp(-(w*w+pow(x-6.0,2.0)*0.25)/40.0)*0.55*h*step(0.4,z2.y)*cham);o=tren(vec4(mix(giua,sang,0.88),0.96)*(1.0-smoothstep(0.45,1.05,abs(w-0.8*sin(x*0.35))/(1.5*sin(clamp(x/15.0,0.0,1.0)*3.1416)+0.12)))*step(0.0,x)*step(x,15.0)*h*cham,o);}
	float k=smoothstep(0.34,0.52,t)*(1.0-smoothstep(0.64,0.80,t)),L=ban_kinh*mix(0.95,0.72,smoothstep(0.5,0.7,t)),f=0.0;for(float i=0.0;i<42.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+5.0);float g=(i+z.x*0.8)/42.0*PI2,l=L*(0.35+0.65*z.y);vec2 u=vec2(cos(g),sin(g));float x=dot(p,u),w=abs(dot(p,vec2(-u.y,u.x)));f=max(f,(1.0-smoothstep(0.0,1.5*(1.0-x/l)+0.25,w))*step(0.0,x)*step(x,l)*(1.0-0.72*x/l));}
	o=cong(o,vec4(mix(toi,giua,0.8),0.80)*exp(-r*r/(ban_kinh*ban_kinh*0.050))*k*chum_tia);o=cong(o,vec4(mix(giua,sang,0.55*f),0.92)*f*k*chum_tia);float l=length(p*vec2(1.0,1.3))/11.0+(0.5-min_hat(p/3.0))*0.5;o=cong(o,vec4(sang,0.97)*(1.0-smoothstep(0.35,1.0,l))*k*chum_tia);
	float tk=smoothstep(0.62,0.74,t)*(1.0-smoothstep(0.86,1.0,t)),n=may(p/9.0+3.0),bk=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.7+4.0);float g=i*1.05+z.x;bk+=1.0-smoothstep(0.5,1.0,length(p-vec2(cos(g),sin(g))*ban_kinh*0.17*(0.5+z.y))/(ban_kinh*(0.10+0.07*z.x))+(0.5-n)*0.5);}o=cong(o,vec4(mix(toi*1.2,mix(giua,sang,0.45),smoothstep(0.30,0.80,n)),0.86)*min(bk,1.0)*0.95*tk*khoi_tan);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
