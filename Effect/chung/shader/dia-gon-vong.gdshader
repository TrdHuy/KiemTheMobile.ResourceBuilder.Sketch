shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đĩa khí tím phẳng, viền sáng trên dưới, các vòng gợn nhỏ nở ra rồi tan trên mặt. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 115.0, 1) = 54.0; // Bán kính đĩa
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.76; // Độ nghiêng
uniform float so_gon : hint_range(3.0, 20.0, 1) = 11.0; // Số vòng gợn
uniform float mat_dia : hint_range(0.0, 2.0, 0.01) = 1.0; // Mặt đĩa
uniform float gon : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng gợn
uniform float vien_dia : hint_range(0.0, 2.0, 0.01) = 1.0; // Viền đĩa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.32, 0.12, 0.44); // Màu đậm
uniform vec3 giua : source_color = vec3(0.28, 0.16, 0.62); // Màu chính
uniform vec3 sang : source_color = vec3(0.68, 0.48, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),a=atan(d.y,d.x),y=r/ban_kinh,k=0.5-0.5*cos(t*PI2);vec4 o=vec4(0.0);o=vec4(mix(toi,giua,k*0.45),0.75)*(1.0-smoothstep(0.93,1.06,y))*0.70*mat_dia;
	o=cong(o,vec4(giua,0.22)*exp(-pow((y-0.98)/0.07,2.0))*0.55);float s=smoothstep(0.35,1.0,abs(sin(a+0.12*sin(t*PI2)))),e=(y-0.985)*ban_kinh/1.0,e2=(y-0.935)*ban_kinh/0.8;o=cong(o,vec4(mix(giua*1.4,sang,0.75),0.86)*(exp(-e*e)+0.45*exp(-e2*e2))*(0.10+0.90*s)*mix(0.72,1.0,k)*vien_dia);
	float f=0.0;for(float i=0.0;i<so_gon;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+3.0);float x=fract(t-0.18-0.42*z2.x),g=i*2.39996,R=ban_kinh*(0.05+0.24*x*(0.7+0.6*z2.y)),l=length(d-vec2(cos(g),sin(g))*ban_kinh*0.80*sqrt(z.y));f+=(exp(-pow((l-R)/1.0,2.0))+0.5*exp(-pow((l-R*0.72)/0.9,2.0)))*smoothstep(0.0,0.08,x)*(1.0-smoothstep(0.35,0.72,x));}
	o=cong(o,vec4(mix(giua*1.5,sang,0.72),0.85)*min(f,1.0)*0.85*(1.0-smoothstep(0.94,0.99,y))*gon);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
