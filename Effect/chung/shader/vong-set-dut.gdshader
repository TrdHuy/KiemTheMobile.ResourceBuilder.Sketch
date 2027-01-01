shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Những sợi sét mảnh đứt quãng chạy thành nhiều vòng lồng nhau, chớp trắng bật sáng đây đó, vòng tan dần từ ngoài vào.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 85.0, 1) = 42.0; // Vòng ngoài
uniform float so_vong : hint_range(2.0, 9.0, 1) = 6.0; // Số vòng
uniform float soi_set : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi sét
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.30, 0.34, 0.38); // Màu đậm
uniform vec3 giua : source_color = vec3(0.78, 0.82, 0.86); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),hien=smoothstep(-0.04,0.06,t),k=floor(t*7.0);vec4 o=vec4(0.0);float f=0.0,g=0.0;
	for(float i=0.0;i<so_vong;i+=1.0){vec2 z=bam(i*3.3+hat_giong+k*0.37),z2=bam(i*5.1+k*1.7+3.0);vec2 c=(z-0.5)*7.0;float h=(i+1.0)/so_vong,R=ban_kinh*(0.20+0.80*h),l=length(p-c),b=atan(p.y-c.y,p.x-c.x);vec2 v=vec2(cos(b),sin(b))*R;float zz=(min_hat(v/7.0+30.0+i*13.0+k*3.0)-0.5)*11.0+(min_hat(v/2.6+70.0+i*7.0+k*5.0)-0.5)*4.0,d=abs(l-R-zz),dt=smoothstep(0.36,0.52,may(v/8.0+9.0+i*21.0+k*2.0)),cc=1.0-smoothstep(0.86-0.42*h,1.02-0.40*h,t);f+=(1.0-smoothstep(0.05,0.95,d))*dt*cc*(0.5+0.5*z2.x);g+=exp(-d*d/9.0)*dt*cc;}
	o=vec4(toi,0.5)*min(g,1.0)*0.42*hien*soi_set;o=cong(o,vec4(mix(giua,sang,0.25),0.90)*min(f,1.0)*0.90*hien*soi_set);
	float w=0.0,q=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+2.0);float ag=i*2.39996;vec2 c=p-vec2(cos(ag),sin(ag))*ban_kinh*(0.12+sqrt(z.y)*(0.25+1.05*ra(t/0.6))),b=abs(c);float s=smoothstep(0.25*z2.x-0.05,0.25*z2.x+0.05,t)*(1.0-smoothstep(0.46+0.40*z2.y,0.60+0.40*z2.y,t)),co=1.0+1.8*z2.x*z2.x;w+=(dom(c,co)+0.55*(exp(-b.x*1.2-b.y*0.42)+exp(-b.y*1.2-b.x*0.42)+exp(-abs(c.x+c.y)*0.9-length(c)*0.30)))*s;q+=exp(-dot(c,c)/(co*co*9.0))*s;}
	o=cong(o,vec4(giua,0.5)*min(q,1.0)*0.40*chop);o=cong(o,vec4(sang,0.96)*min(w,1.0)*chop);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
