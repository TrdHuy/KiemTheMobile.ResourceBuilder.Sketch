shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các vòng đôi mảnh lần lượt nở ra lệch tâm, giao nhau rồi mờ dần, vòng đầu ở lại lâu nhất.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(8.0, 90.0, 0.5) = 29.0; // Vòng lớn nhất
uniform float so_vong : hint_range(1.0, 8.0, 1) = 4.0; // Số vòng
uniform float net_vong : hint_range(0.4, 4.0, 0.1) = 0.8; // Nét vòng
uniform float cach_doi : hint_range(0.4, 0.95, 0.01) = 0.76; // Vòng trong
uniform float khi_giua : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí giữa hai vòng
uniform float lech_tam : hint_range(0.0, 40.0, 0.5) = 13.0; // Lệch tâm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.60, 0.34, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.62, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.86, 0.40); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);
	for(float i=0.0;i<so_vong;i+=1.0){vec2 z=bam(i*3.7+hat_giong+2.0);float t0=i*0.125,s=clamp((t-t0+0.02)/(i==so_vong-1.0?0.66:0.52),0.0,1.0),R=ban_kinh*(0.42+0.58*ra(s))*(0.80+0.20*fract(i*0.5+0.5)*2.0*0.5),g=i*2.4+0.6;vec2 c=i==0.0?vec2(0.0):vec2(-cos(g)*0.9,sin(g)*0.7)*lech_tam*(0.7+0.4*z.y);
		float r=length(p-c),a=step(0.001,s)*(1.0-smoothstep(0.45,1.0,s)),v=exp(-pow((r-R)/net_vong,2.0)),v2=exp(-pow((r-R*cach_doi)/net_vong,2.0)),k=smoothstep(R*cach_doi,R*cach_doi+1.5,r)*(1.0-smoothstep(R-1.5,R,r));
		o=cong(o,vec4(toi,0.6)*k*0.42*a*khi_giua);o=cong(o,vec4(mix(giua,sang,(1.0-s)*0.45),0.88)*(v+v2*0.88)*a);o=cong(o,vec4(giua,0.3)*exp(-abs(r-R)/3.2)*0.20*a);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
