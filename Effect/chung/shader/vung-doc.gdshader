shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vũng độc trên đất: nước đục hai màu loang nhau, bong bóng phồng lên rồi vỡ, hơi độc bốc nhẹ. Tắt "Hiện rồi tắt" để lặp hoặc giữ nguyên hình.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 64.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.66; // Độ nghiêng
uniform float mat_vung : hint_range(0.0, 1.5, 0.01) = 1.0; // Mặt vũng
uniform float so_bong : hint_range(0.0, 16.0, 1) = 10.0; // Số bong bóng
uniform float co_bong : hint_range(3.0, 20.0, 0.5) = 9.0; // Cỡ bong bóng
uniform float hoi_doc : hint_range(0.0, 1.5, 0.01) = 0.5; // Hơi độc
uniform float van_song : hint_range(0.0, 1.5, 0.01) = 0.6; // Vân sóng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.26, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.26, 0.78, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.72); // Màu sáng
uniform vec3 mau_hai : source_color = vec3(0.24, 0.26, 0.72); // Màu loang
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.12,0.65),vao_ra),R=ban_kinh*mix(1.0,0.5+0.5*ra(t/0.5),vao_ra),r=length(d);vec4 o=vec4(0.0);
	float n1=texture(nhieu,d*0.0072+vong(0.05)).r,n2=texture(nhieu,d*0.017-vong(0.05)+0.35).r,n=n1*0.6+n2*0.4,lo=smoothstep(0.38,0.62,texture(nhieu,d*0.0048+vong(0.04)+0.7).r);vec3 A=mix(toi,mau_hai*0.45,lo),B=mix(giua,mau_hai,lo);
	float mep=1.0-smoothstep(R*0.62,R,r+(n-0.5)*R*0.45);o=mem(mep*(0.55+0.6*n)*mat_vung,A,mix(A,B,0.75),B,0.80);
	float v=1.0-smoothstep(0.0,0.055,abs(n-0.5));o=tren(mem(v*mep*van_song,A,B,sang,0.70),o);
	float b=(r+(n-0.5)*R*0.45-R*0.74)/(R*0.07);o=tren(mem(exp(-b*b)*0.7*van_song,A,B,sang,0.65),o);
	// bong bóng: vòm trong, viền sáng, vệt sáng trên trái, vỡ thành vành
	for(float i=0.0;i<16.0;i+=1.0){if(i>=so_bong)break;vec2 z=bam(i*5.7+hat_giong+2.0),z2=bam(i*3.3+7.0);float k=fract(z2.x+t),gg=i*2.39996+z.x,l=muot(0.0,0.62,k),vo=muot(0.68,0.90,k),co_=co_bong*(0.55+0.6*z2.y)*(0.25+0.75*l)*(1.0+0.45*vo);
		vec2 c=vec2(cos(gg),sin(gg)*nghieng)*R*0.66*sqrt((i+0.6)/so_bong)-vec2(0.0,2.0*l),e=p-c;e.y*=mix(1.12,1.6,step(0.0,e.y));float q=length(e)/co_,hi=muot(0.0,0.10,k)*(1.0-muot(0.86,1.0,k)),w=1.0/co_,a=1.0-smoothstep(1.0-w,1.0+w*0.6,q),vi=exp(-pow((q-0.93)*co_*0.8,2.0));
		o=tren(mem((0.35+0.45*q*q)*a*(1.0-vo),A,B,sang,0.60)*hi,o);o=tren(vec4(mix(B,sang,0.7),0.85)*vi*hi*(0.45+0.55*smoothstep(0.8,-0.8,e.y/co_))*(1.0-0.5*vo),o);float g=exp(-dot(e/co_+vec2(0.34,0.42),e/co_+vec2(0.34,0.42))*22.0)*(1.0-vo)*hi;o=tren(vec4(mix(sang,vec3(1.0),0.6),0.9)*g,o);}
	if(hoi_doc>0.0){float s=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*4.7+hat_giong+9.0),z2=bam(i*8.1+1.0);float k=fract(z2.x+t),gg=i*2.39996;vec2 e=(p-vec2(cos(gg),sin(gg)*nghieng)*R*0.6*sqrt((i+0.5)/9.0)+vec2(0.0,k*R*0.55))/(R*(0.12+0.16*k));s+=exp(-dot(e,e))*sin(k*3.1416)*(0.5+0.5*z.y);}o=tren(mem(s*hoi_doc*(0.4+1.0*n2),toi,giua,sang,0.55),o);}
	COLOR=cuoi(o*env)*COLOR.a;
}
