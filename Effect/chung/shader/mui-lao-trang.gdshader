shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mũi lao trắng dài nhọn bay ngang, hai bên có hàng mũi nhỏ lúc khép lúc xòe, đuôi hóa khói lục. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(10.0, 100.0, 1) = 40.0; // Mũi cách tâm
uniform float dai_lao : hint_range(20.0, 90.0, 1) = 46.0; // Lao dài
uniform float xoe : hint_range(0.0, 40.0, 1) = 22.0; // Xòe rộng
uniform float lao_chinh : hint_range(0.0, 2.0, 0.01) = 1.0; // Lao chính
uniform float lao_con : hint_range(0.0, 2.0, 0.01) = 1.0; // Lao con
uniform float duoi_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi lục

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.42, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.22, 0.78, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	float n=min_hat(vec2(x/5.0+t*0.0,y/1.2)),k=0.5-0.5*cos(t*PI2+0.6);
	for(float i=0.0;i<4.0;i+=1.0){float s=mod(i,2.0)*2.0-1.0,h=floor(i*0.5)+1.0,yy=s*xoe*k*(h==1.0?0.62:1.15),x0=-dai_lao*(0.62+0.10*h),w=y-yy,u=(x-x0)/(dai_lao*0.32),hi=smoothstep(0.10,0.45,k)*(h==1.0?1.0:smoothstep(0.55,0.90,k));o=cong(o,vec4(mix(toi,giua,0.6),0.7)*exp(-w*w/5.0)*smoothstep(-2.7,-0.6,u)*(1.0-smoothstep(-0.4,0.4,u))*(0.5+0.7*n)*0.80*hi*duoi_luc);o=cong(o,vec4(vec3(0.72,0.86,0.72),0.5)*exp(-w*w/12.0-u*u*1.3)*0.52*hi*lao_con);o=tren(vec4(mix(giua,sang,smoothstep(-1.0,0.1,u)),0.94)*(1.0-smoothstep(0.55,1.05,abs(w)/(3.0*sqrt(max(1.0-abs(u),0.0))+0.1)))*step(abs(u),1.0)*(h==1.0?1.0:0.72)*hi*lao_con,o);}
	float u=(x+dai_lao)/dai_lao,w=u<0.42?mix(6.2,5.0,u/0.42):5.0*pow(max(1.0-(u-0.42)/0.58,0.0),1.5)+0.35;o=cong(o,vec4(vec3(0.66,0.80,0.68),0.55)*exp(-pow(y/(w+4.0),2.0))*smoothstep(-0.25,0.10,u)*(1.0-smoothstep(0.80,1.10,u))*0.62*lao_chinh);
	float dl=smoothstep(-0.95,-0.10,u)*(1.0-smoothstep(0.10,0.32,u))*exp(-pow(y/(5.0+2.5*(1.0-u)*k),2.0));o=cong(o,vec4(mix(toi,giua,smoothstep(-0.6,0.1,u)),0.82)*dl*(0.45+0.85*smoothstep(0.35,0.7,n))*0.95*duoi_luc);
	float th=(1.0-smoothstep(w-0.9,w+0.4,abs(y)))*smoothstep(0.0,0.10,u)*step(u,1.0),kh=(1.0-smoothstep(0.5,1.2,abs(abs(y)-2.6)))*(1.0-smoothstep(0.30,0.48,u));o=tren(vec4(mix(sang,vec3(0.62,0.80,0.64),kh*0.55),0.97)*th*lao_chinh,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
