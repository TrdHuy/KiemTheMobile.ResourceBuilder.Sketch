shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Trận đèn ma: các ngọn lửa ma cháy quanh người trên màn sương tối, vòm khí mỏng và tia quét. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float so_den : hint_range(3.0, 9.0, 1) = 5.0; // Số đèn
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 58.0; // Bán kính vòng đèn
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.6; // Độ nghiêng
uniform float cao_lua : hint_range(12.0, 70.0, 1) = 36.0; // Ngọn lửa cao
uniform float suong : hint_range(0.0, 1.5, 0.01) = 1.0; // Sương tối
uniform float rong_suong : hint_range(30.0, 140.0, 1) = 92.0; // Bán kính sương
uniform float vom_khi : hint_range(0.0, 1.5, 0.01) = 0.7; // Vòm khí
uniform float tia_quet : hint_range(0.0, 1.5, 0.01) = 0.8; // Tia quét
uniform float noi_den : hint_range(0.0, 1.5, 0.01) = 0.6; // Nét nối các đèn
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.24, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.70, 0.32); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 1.0, 0.74); // Màu sáng
uniform vec3 mau_suong : source_color = vec3(0.22, 0.10, 0.44); // Màu sương
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
vec2 cho_den(float i){float g=(i+0.25)/so_den*PI2-1.5708;return vec2(cos(g),sin(g)*nghieng)*ban_kinh;}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,0.72);float env=mix(1.0,bien(0.14,0.66),vao_ra),r=length(d),R=rong_suong*mix(1.0,0.6+0.4*ra(t/0.5),vao_ra);vec4 o=vec4(0.0);
	float n=texture(nhieu,d*0.0078+vong(0.05)).r*0.6+texture(nhieu,d*0.020-vong(0.05)+0.4).r*0.4;o=mem((1.0-smoothstep(R*0.25,R,r+(n-0.5)*R*0.50))*(0.40+0.85*n)*suong,mau_suong*0.30,mau_suong,mix(mau_suong,vec3(1.0),0.3),0.82);
	if(noi_den>0.0){float m=99.0;for(float i=0.0;i<9.0;i+=1.0){if(i>=so_den)break;vec2 a=cho_den(i),b=cho_den(mod(i+2.0,so_den));m=min(m,doan(p,a,b));}float x=0.6+0.4*sin(t*PI2);o=tren(mem(exp(-m*m*0.09)*noi_den*x,toi,giua,sang,0.62),o);float l=(1.0-smoothstep(0.2,1.2,m))*min(noi_den,1.0)*x;o=tren(vec4(mix(giua,sang,0.4)*l,l*0.8),o);}
	if(vom_khi>0.0){vec2 q=(p+vec2(0.0,ban_kinh*0.35))/vec2(0.86,1.12);float x=length(q)/ban_kinh,a=(0.05+0.75*pow(min(x,1.0),5.0))*(1.0-smoothstep(0.97,1.03,x));o=tren(mem(a*vom_khi,toi,giua,sang,0.55),o);}
	if(tia_quet>0.0)for(float i=0.0;i<2.0;i+=1.0){float g=mix(-2.1,-1.0,i)+0.35*sin(t*PI2+i*2.0);vec2 u=vec2(cos(g),sin(g));float l=dot(p,u),ng=abs(dot(p,vec2(-u.y,u.x))),w=2.0+max(l,0.0)*0.05,h=clamp(l/(rong_suong*1.05),0.0,1.0);o=tren(mem(exp(-ng*ng/(w*w))*smoothstep(0.0,0.10,h)*(1.0-smoothstep(0.35,1.0,h))*tia_quet*(0.5+0.5*sin(t*PI2*1.0+i*3.0+1.0)),toi,giua,sang,0.70),o);}
	// đèn: quầng dưới chân, lửa thuôn lên có lõi sáng, tàn bay
	for(float i=0.0;i<9.0;i+=1.0){if(i>=so_den)break;vec2 c=cho_den(i),e=p-c,z=bam(i*3.7+hat_giong+2.0);float bat=mix(1.0,muot(0.04+0.05*i,0.18+0.05*i,t),vao_ra),H=cao_lua*(0.85+0.15*sin(PI2*(t*2.0+z.x)));
		vec2 q=e/vec2(1.0,0.45);o=tren(mem(exp(-dot(q,q)/(cao_lua*cao_lua*0.14))*bat*0.95,toi,giua,sang,0.70),o);
		float h=-e.y/H,nl=texture(nhieu,vec2(e.x*0.020+z.x,e.y*0.014+t+z.y)).r-0.5,x=e.x+nl*H*0.42*clamp(h,0.0,1.0),w=H*0.24*sqrt(max(clamp(h+0.10,0.0,1.0),0.0))*pow(max(1.0-h,0.0),0.85)*1.9+0.01,v=exp(-x*x/(w*w))*step(-0.10,h)*step(h,1.0);
		o=tren(mem(exp(-dot(e+vec2(0.0,H*0.4),e+vec2(0.0,H*0.4))/(H*H*0.30))*bat*0.75,toi,giua,sang,0.60),o);o=tren(mem(v*1.35*bat,toi,giua,sang,0.92),o);float l=exp(-x*x/(w*w*0.16))*smoothstep(-0.05,0.10,h)*(1.0-smoothstep(0.25,0.62,h))*bat;o=tren(vec4(mix(sang,vec3(1.0),0.4)*l,l*0.85),o);
		float s=0.0;for(float j=0.0;j<4.0;j+=1.0){vec2 y=bam(i*4.0+j+40.0);float k=fract(y.x+t);s+=dom(e-vec2((y.y-0.5)*H*0.7,-H*(0.5+0.9*k)),0.9+0.8*y.y)*sin(k*3.1416);}s=min(s,1.0)*bat;o=cong(o,vec4(sang*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
