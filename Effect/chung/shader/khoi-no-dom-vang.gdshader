shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khói ngọc cuộn trong bầu dẹt vàng lục, bầu vỡ thành đám khói loang, đốm vàng tung khắp.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 95.0, 1) = 84.0; // Loang rộng
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói vàng lục
uniform float khoi_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói ngọc
uniform float bau : hint_range(0.0, 2.0, 0.01) = 1.0; // Mép bầu
uniform float dom_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.22, 0.44, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.46, 0.72, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 0.90, 0.24); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.50, 0.92, 0.54); // Màu khói ngọc
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float s=ra(t/0.60),tat=1.0-smoothstep(0.52,0.92,t),n=may(p/15.0+vec2(t*0.8,3.0)),n2=may(p/7.0+vec2(9.0,-t)),h=min_hat(p/1.8);vec4 o=vec4(0.0);vec2 d=(p-vec2(0.0,2.0))/vec2(1.0,mix(0.76,0.94,smoothstep(0.35,0.7,t)));float R=ban_kinh*(0.50+0.50*s),vo=smoothstep(0.30,0.55,t),r=length(d)+(n-0.5)*ban_kinh*mix(0.02,0.75,vo),y=r/R;
	float th=1.0-smoothstep(mix(0.97,0.72,vo),mix(1.01,1.05,vo),y);o=vec4(mix(toi,giua,smoothstep(0.35,0.68,n2)),0.74)*th*(0.35+0.75*smoothstep(0.30,0.70,n))*0.82*smoothstep(-0.02,0.12,t)*tat*khoi;
	o=cong(o,vec4(sang,0.75)*exp(-pow((y-0.985)*R/1.5,2.0))*0.26*(1.0-vo)*smoothstep(0.02,0.14,t)*bau);
	// đốm mờ lớn vàng lục trong khói
	float b=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+2.0);float g=i*2.39996;b+=exp(-dot(p-vec2(cos(g),sin(g)*0.8)*R*0.85*sqrt(z.x),p-vec2(cos(g),sin(g)*0.8)*R*0.85*sqrt(z.x))/(14.0+40.0*z.y));}o=cong(o,vec4(mix(giua,sang,0.35),0.6)*min(b,1.0)*0.42*th*tat*khoi);
	// khói ngọc: dải cuộn từ dưới lên rồi tản sang hai bên
	vec2 w=p+vec2(may(p/20.0+vec2(t*2.0,1.0))-0.5,may(p/20.0+vec2(5.0,t*2.0))-0.5)*46.0;float x2=ban_kinh*(0.05+0.52*s),dk=min(length((w-vec2(x2,-14.0+20.0*s))/vec2(1.0,1.35)),length((w-vec2(-x2,16.0-14.0*s))/vec2(1.35,1.0))),kn=1.0-smoothstep(0.35,1.0,dk/(ban_kinh*(0.30+0.13*s))+(n2-0.5)*0.9);kn=max(kn,(1.0-smoothstep(0.4,1.0,length((w-vec2(2.0,26.0))/vec2(1.0,1.2))/(ban_kinh*0.32)+(n2-0.5)*0.8))*(1.0-smoothstep(0.20,0.45,t)));
	o=tren(vec4(mix(mau_ngoc*0.62,mix(mau_ngoc,vec3(1.0),0.25),smoothstep(0.36,0.70,n2+0.15*h)),0.80)*kn*mix(0.95,0.62,smoothstep(0.2,0.7,t))*tat*khoi_ngoc,o);
	float f=0.0;for(float i=0.0;i<90.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996,s2=ra((t+0.12)/(0.55+0.45*z2.x));vec2 c=vec2(cos(g),sin(g)*0.86)*ban_kinh*0.90*pow(z.y,0.95)*s2+vec2(0.0,-34.0*(1.0-s2)+16.0*t*t);float co=0.55+0.9*z2.y*z2.y;f+=(1.0-smoothstep(0.7,1.25,length(p-c)/co))*(1.0-smoothstep(0.68+0.3*z2.x,0.80+0.25*z2.x,t));}
	o=tren(vec4(mix(vec3(1.0,1.0,0.90),vec3(0.95,0.86,0.24),smoothstep(0.05,0.45,t)),0.95)*min(f,1.0)*dom_vang,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
