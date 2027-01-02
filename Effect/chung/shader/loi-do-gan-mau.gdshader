shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lõi lửa đỏ sáng trắng treo trong bầu gân máu đỏ chằng chịt, dưới ánh lục vàng, trên khói sẫm bốc cao. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(12.0, 50.0, 1) = 25.0; // Bầu rộng
uniform float cao_khoi : hint_range(40.0, 110.0, 1) = 84.0; // Khói cao
uniform float gan_mau : hint_range(0.0, 2.0, 0.01) = 1.0; // Gân máu
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float khoi_sam : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói sẫm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.34, 0.02, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.92, 0.14, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.86, 0.52); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.94, 0.08, 0.34); // Màu gân trên
uniform vec3 mau_luc : source_color = vec3(0.56, 0.58, 0.04); // Màu đáy
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,28.0);float y=c.y,ti=t*PI2,W=ban_kinh*(y>0.0?sqrt(max(1.0-pow(y/(ban_kinh*1.35),2.0),0.0)):mix(1.0,0.34,smoothstep(0.0,-ban_kinh*2.0,y))),n=mix(may(p/8.0+vec2(2.0,t*5.0)),may(p/8.0+vec2(2.0,(t-1.0)*5.0)),t);vec4 o=vec4(0.0);
	// khói sẫm bốc lên
	float yk=clamp(-(y+10.0)/cao_khoi,0.0,1.0),wk=ban_kinh*mix(0.85,0.26,yk);o=vec4(0.12,0.09,0.09,0.75)*(1.0-smoothstep(0.35,1.05,abs(c.x-3.0*sin(yk*6.0-ti)*yk)/wk+(0.5-n)*0.7))*smoothstep(12.0,-8.0,y)*(1.0-smoothstep(0.55,1.0,yk+(0.5-n)*0.3))*(1.0-smoothstep(0.85,0.99,yk))*0.66*khoi_sam;
	// bầu trong: đỏ trên, lục vàng dưới
	float l=length(c/vec2(W+0.5,ban_kinh*1.35)),bx=1.0-smoothstep(0.45,1.05,abs(c.x)/(W+0.5)),by=smoothstep(-ban_kinh*1.9,-ban_kinh*0.7,y)*(1.0-smoothstep(ban_kinh*0.9,ban_kinh*1.35,y));o=cong(o,vec4(mix(giua,mau_luc,smoothstep(-4.0,24.0,y)*(1.0-smoothstep(0.3,0.9,abs(c.x)/(W+0.5)))),0.72)*bx*by*(0.40+0.5*n)*0.92*loi_sang);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),1.5))/max(o.a,0.002));o=vec4(0.0);
	// gân: hai lớp nhiễu mảnh, tua ra ngoài thưa dần
	float s=abs(c.x)/(W+0.5),a1=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 k=p/(3.6+i*1.4)+vec2(i*9.0,i*4.0);float m=mix(min_hat(k+vong(0.35)),min_hat(xoay(0.6)*k*1.4+i),0.4);a1=max(a1,1.0-smoothstep(0.010,0.048,abs(m-0.5)));}
	float vg=smoothstep(0.15,0.75,s)*(1.0-smoothstep(0.95,1.50,s+0.35*(n-0.5)))*smoothstep(-ban_kinh*2.2,-ban_kinh*1.2,y)*(1.0-smoothstep(ban_kinh*1.25,ban_kinh*1.75,y));vg=max(vg,smoothstep(ban_kinh*0.7,ban_kinh*1.1,y)*(1.0-smoothstep(ban_kinh*1.3,ban_kinh*1.8,y+s*5.0))*(1.0-smoothstep(0.7,1.4,abs(c.x)/ban_kinh)));o=cong(o,vec4(mix(mix(mau_hong,giua,smoothstep(-30.0,-4.0,y)),toi*1.5,smoothstep(0.9,1.4,s)),0.88)*a1*vg*0.90*gan_mau);
	// lõi sáng
	o=tren(net_chung(o,1.0,1.0,1.0),mem);
	vec2 q=p-vec2(0.0,17.0);float lo=0.92+0.08*sin(ti*2.0);o=cong(o,vec4(mix(giua,sang,0.35),0.80)*exp(-dot(q,q)/(ban_kinh*ban_kinh*0.26))*0.84*lo*loi_sang);o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.97)*exp(-pow(dot(q,q)/(ban_kinh*ban_kinh*0.050),1.2))*loi_sang);COLOR=cuoi(o)*COLOR.a;
}
