shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hàng phi tiêu mảnh bay ngang nhau trong quầng khí, mỗi tiêu kéo một vệt mờ, giữa có bụi sáng. Lặp được.
group_uniforms Hinh;
uniform float rong_hang : hint_range(10.0, 90.0, 1) = 42.0; // Hàng rộng
uniform float dai_vet : hint_range(20.0, 130.0, 1) = 64.0; // Vệt dài
uniform float mui : hint_range(0.0, 70.0, 1) = 26.0; // Mũi cách tâm
uniform float tieu : hint_range(0.0, 2.0, 0.01) = 1.0; // Phi tiêu
uniform float vet_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt mờ
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.12, 0.58); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.38, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 0.97, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);float W=rong_hang*0.5;
	o=vec4(toi,0.6)*exp(-pow(max(abs(y)-W*0.7,0.0)/(W*0.42),2.0))*smoothstep(-dai_vet*1.15,-dai_vet*0.25,x)*(1.0-smoothstep(4.0,24.0,x))*0.62*vet_mo;
	for(float i=0.0;i<5.0;i+=1.0){float ph=i*0.2,yy=(i-2.0)/2.0*W*(0.94+0.06*sin((t+ph)*PI2)),xx=-2.2*abs(i-2.0)+(i==2.0?7.0:0.0)+1.6*sin((t+ph)*PI2),u=x-xx,w=y-yy;float qx=abs(sin((t+ph)*PI2))*0.75+0.25;
		o=cong(o,vec4(giua,0.6)*exp(-w*w/5.0)*smoothstep(-dai_vet,-4.0,u)*step(u,2.0)*0.62*vet_mo);float L=i==2.0?17.0:8.0,th=(1.0-smoothstep(0.55,1.0,abs(w)/(1.9*max(1.0-abs(u)/L,0.0)+0.1)))*step(abs(u),L),ng=(1.0-smoothstep(0.55,1.0,abs(u)/(1.5*max(1.0-abs(w)/(5.5*qx),0.0)+0.1)))*step(abs(w),5.5*qx);o=cong(o,vec4(giua,0.7)*exp(-(u*u*0.35+w*w)/16.0)*0.70*tieu);o=tren(vec4(mix(giua,sang,0.92),0.96)*max(th,ng)*tieu,o);}
	float f=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float s=fract(z.x+t);f+=dom(vec2(x+2.0+dai_vet*0.92*s,(y-(z.y-0.5)*7.0*(1.0+0.7*s))*1.1),0.7+0.7*z2.x)*(1.0-s)*smoothstep(0.0,0.1,s);}o=cong(o,vec4(sang,0.92)*min(f,1.0)*bui_sang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
