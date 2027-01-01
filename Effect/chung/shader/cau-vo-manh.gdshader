shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu than lửa vỡ tung: bụi mù bung ra, mảnh sáng văng khắp nơi rồi còn lại tàn lửa rơi rụng.
group_uniforms Hinh;
uniform float dau : hint_range(4.0, 40.0, 0.5) = 12.0; // Cỡ cầu
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 62.0; // Vỡ rộng
uniform float bui_mu : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi mù
uniform float manh : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh vỡ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.50, 0.15, 0.01); // Màu than
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.06); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.40); // Màu sáng
uniform vec3 mau_bui : source_color = vec3(0.62, 0.50, 0.08); // Màu bụi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float s=ra((t-0.16)/0.62),n=may(p/12.0+vec2(t*2.0,0.0)),n2=min_hat(p/2.4+9.0);vec4 o=vec4(0.0);
	float x=length(p)/(ban_kinh*(0.45+0.58*s))+(0.5-n)*0.95,b=(1.0-smoothstep(0.45,1.0,x))*0.72*smoothstep(0.10,0.28,t)*(1.0-smoothstep(0.50,0.88,t));o=vec4(mix(mau_bui,toi*1.25,smoothstep(0.32,0.72,t)),0.66)*b*(0.18+0.55*n)*bui_mu;
	float r=length(p)/dau+(0.5-n2)*0.30,m=(1.0-smoothstep(0.90,1.04,r))*(1.0-smoothstep(0.17,0.26,t))*smoothstep(-0.03,0.03,t),h=smoothstep(0.15,0.85,n2*0.55-(p.y+p.x*0.3)/dau*0.45+0.35);o=tren(vec4(mix(mix(toi*0.6,giua,smoothstep(0.0,0.6,h)),sang,smoothstep(0.65,1.0,h)),1.0)*m*0.96,o);
	float no=exp(-dot(p,p)/(130.0+900.0*s))*smoothstep(0.15,0.24,t)*(1.0-smoothstep(0.30,0.50,t));o=cong(o,vec4(mix(giua,sang,0.7),0.8)*no*0.55);
	for(float i=0.0;i<76.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.7+2.0);float g=z.x*PI2,k=ban_kinh*(0.18+0.90*sqrt(z.y))*s;vec2 q=xoay(z2.y*6.0+t*3.0)*(p-vec2(cos(g),sin(g)*0.92)*k-vec2(0.0,14.0*s*t));float co=(1.2+3.6*z2.x*z2.x)*mix(1.25,0.55,t),e=abs(q.x)/co+abs(q.y)/(co*0.62);float a=(1.0-smoothstep(0.72,1.25,e))*smoothstep(0.17,0.25,t)*(1.0-smoothstep(0.60+0.30*z2.y,0.72+0.28*z2.y,t))*manh;o=tren(vec4(z2.y<0.28?toi*0.75:mix(giua,sang,z2.y*(1.0-0.5*t)),1.0)*a*0.95,o);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
