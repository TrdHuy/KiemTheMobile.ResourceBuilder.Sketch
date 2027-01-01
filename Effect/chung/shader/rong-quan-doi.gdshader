shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hai con rồng lửa nối đuôi lượn theo hình số tám dựng đứng quanh người, khói đỏ cam bốc phía sau, vảy lửa lấp lánh. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 60.0, 1) = 38.0; // Vòng lượn rộng
uniform float cao_vong : hint_range(30.0, 80.0, 1) = 58.0; // Vòng lượn cao
uniform float dai_than : hint_range(0.2, 0.5, 0.01) = 0.46; // Thân dài
uniform float day_than : hint_range(8.0, 50.0, 1) = 21.0; // Thân dày
uniform float khoi_do : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đỏ
uniform float vay_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Vảy lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.52, 0.10, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.42, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.82, 0.34); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q
vec4 ve_vat(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r,bo=smoothstep(-2.0,-0.4,d)*dam()*0.6;
	return tren(vec4(tong(e*0.95,toi,giua,sang)*a,a*0.94),vec4(muc(toi)*bo,bo));
}
vec2 duong(float u){float g=u*PI2;return vec2(sin(g*2.0)*ban_kinh*(cos(g)>0.0?1.0:0.86),-cos(g)*cao_vong+22.0*sin(g)*sin(g));}
void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);float n0=may(p/13.0+vec2(3.0,t*3.0)),n1=may(p/13.0+vec2(3.0,(t-1.0)*3.0)),n=mix(n0,n1,t),l=length(p/vec2(ban_kinh*1.42,cao_vong*1.32));
	o=vec4(mix(toi*1.25,giua,0.45*smoothstep(0.55,1.0,l)),0.66)*(1.0-smoothstep(0.62,1.0,l+(0.5-n)*0.7))*(0.46+0.7*n)*0.50*khoi_do;
	vec4 truoc=vec4(0.0);
	for(float k=0.0;k<2.0;k+=1.0){float best=999.0,ss=0.0,ng=0.0;for(float i=0.0;i<72.0;i+=1.0){float s0=i/72.0,s1=(i+1.0)/72.0;vec2 a=duong(t*0.5+k*0.5-s0*dai_than),b=duong(t*0.5+k*0.5-s1*dai_than),v=b-a;float h=clamp(dot(p-a,v)/dot(v,v),0.0,1.0);vec2 e=p-a-v*h;float dd=length(e);if(dd<best){best=dd;ss=mix(s0,s1,h);ng=(v.x*e.y-v.y*e.x)>0.0?dd:-dd;}}
		o=cong(o,vec4(giua,0.6)*exp(-best*best/(day_than*day_than*0.16))*0.34);vec4 r=ve_vat(vec2((ss-0.5)*200.0,-ng),vec2(200.0,day_than*2.0))*step(best,day_than);truoc=tren(r,truoc);}
	o=tren(truoc,o);
	float f=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.1+3.0);float q=fract(z2.x+t);vec2 c=duong(z.x)*(0.85+0.4*z.y)-vec2(0.0,18.0*q);f+=dom(p-c,0.8+0.8*z2.y)*sin(q*3.1416);}o=cong(o,vec4(sang,0.95)*min(f,1.0)*vay_lua);COLOR=cuoi(net_chung(o,0.0,0.0,1.0))*COLOR.a;
}
