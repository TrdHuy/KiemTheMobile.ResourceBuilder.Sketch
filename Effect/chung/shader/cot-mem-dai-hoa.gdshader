shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột khí mịn dựng quanh người, đậm ở ngang thân và nhạt dần lên đầu, dưới chân là vòng cánh hoa mảnh. Lặp được.
group_uniforms Hinh;
uniform float nua_rong : hint_range(8.0, 60.0, 1) = 26.0; // Nửa bề rộng
uniform float cao : hint_range(40.0, 190.0, 1) = 150.0; // Cột cao
uniform float ban_kinh : hint_range(10.0, 60.0, 1) = 30.0; // Vòng hoa rộng
uniform float cot : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột khí
uniform float vong_hoa : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng hoa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.44, 0.22, 0.54); // Màu đậm
uniform vec3 giua : source_color = vec3(0.68, 0.32, 0.78); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 0.86, 0.94); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,cao*0.42);float y=clamp(-p.y/cao,-0.3,1.2),k=0.5-0.5*cos(t*PI2);vec4 o=vec4(0.0);float n1=min_hat(vec2(p.x/2.4,p.y/4.5+t*20.0)),n2=min_hat(vec2(p.x/2.4,p.y/4.5+(t-1.0)*20.0)),n=mix(n1,n2,t),m1=may(p/12.0+vec2(0.0,t*6.0)),m2=may(p/12.0+vec2(0.0,(t-1.0)*6.0)),m=mix(m1,m2,t);
	float W=nua_rong*mix(0.80,1.10,smoothstep(0.0,0.6,y))*mix(0.92,1.04,k),x=p.x/W+(m-0.5)*0.55,e=exp(-x*x*1.7)*smoothstep(-0.05,0.10,y)*(1.0-smoothstep(0.35,1.0+0.08*k,y+(m-0.5)*0.2));o=vec4(mix(toi,giua,exp(-pow((y-0.22)/0.26,2.0))),0.70)*e*(0.62+0.55*n)*mix(0.98,0.62,smoothstep(0.2,0.9,y))*cot;
	vec2 d=(p-vec2(0.0,4.0))/vec2(1.0,0.52);float r=length(d),a=atan(d.y,d.x),g=PI2/18.0,b=(mod(a+g*0.5,g)-g*0.5)*r,L=ban_kinh*(0.98+0.26*k),R0=ban_kinh*0.76,q=(r-R0)/(L-R0),c=(1.0-smoothstep(0.55,1.0,abs(b)/(2.5*sin(clamp(q,0.0,1.0)*3.1416)+0.01)))*step(0.0,q)*step(q,1.0);o=cong(o,vec4(mix(giua,sang,0.55),0.75)*c*mix(0.80,0.50,k)*vong_hoa);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
