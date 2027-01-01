shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sương vàng nhạt phủ quanh thân người, sao vàng bốn cánh chéo lấp lánh ẩn hiện. Lặp được.
group_uniforms Hinh;
uniform float cao_than : hint_range(40.0, 94.0, 1) = 92.0; // Sương cao
uniform float rong_than : hint_range(20.0, 80.0, 1) = 44.0; // Sương rộng
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.34, 0.36, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.66, 0.68, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.58); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float n=may(p/13.0+vong(0.55)),y=p.y/cao_than,w=rong_than*(1.0-0.30*smoothstep(0.1,-1.0,y)),l=length(vec2(p.x/w,y*1.02));vec4 o=vec4(mix(toi,giua,0.25+0.55*n),0.56)*(1.0-smoothstep(0.20,1.0,l+(0.5-n)*0.75))*(0.62+0.38*smoothstep(-0.4,0.6,y))*0.56*suong;
	float s=0.0,q=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+6.0);vec2 c=xoay(0.7854)*(p-vec2((z.x-0.5)*rong_than*2.7,(fract(i*0.618)-0.5)*cao_than*1.72));float nh=pow(0.5+0.5*sin(PI2*(t+z2.x)),2.0),co=z2.y*z2.y;s+=sao4(c,0.8+0.5*z.y,1.4+8.0*co)*(0.12+0.88*nh);q+=exp(-dot(c,c)/(5.0+10.0*co))*(0.2+0.8*nh);}
	o=cong(o,vec4(giua,0.7)*min(q,1.0)*0.42*sao);o=cong(o,vec4(sang,0.95)*min(s,1.0)*sao);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
