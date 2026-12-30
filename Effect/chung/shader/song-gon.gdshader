shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mặt nước gợn sóng: nhiều vòng mép răng cưa lan từ tâm, mặt nước vân sáng, có sao màu và bụi nước bắn lên. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 140.0, 1) = 66.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.72; // Độ nghiêng
uniform float so_vong : hint_range(2.0, 8.0, 1) = 5.0; // Số vòng sóng
uniform float nhan : hint_range(0.0, 1.0, 0.01) = 0.5; // Mép răng cưa
uniform float mat_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Mặt nước
uniform float cot_nuoc : hint_range(0.0, 2.0, 0.01) = 0.0; // Tia nước bắn lên
uniform float cao_nuoc : hint_range(10.0, 160.0, 1) = 70.0; // Tia nước cao
uniform float nan_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Nan sáng quanh vòng
uniform float so_sao : hint_range(0.0, 10.0, 1) = 5.0; // Số sao màu
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.6; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.23, 0.10, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(0.61, 0.36, 0.94); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 0.88, 1.00); // Màu sáng
uniform vec3 mau_hai : source_color = vec3(0.36, 0.61, 1.00); // Màu sao
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.08,0.60),vao_ra),no=mix(1.0,0.40+0.60*ra(t/0.55),vao_ra),R=ban_kinh*no,r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	float gn=texture(nhieu,vec2(g*0.4775,0.21)+vong(0.03)).r*0.6+texture(nhieu,vec2(g*1.4324,0.63)-vong(0.04)).r*0.4,rr=r*(1.0+(gn-0.5)*0.42*nhan),x=rr/R,n=texture(nhieu,q*0.0105+vong(0.05)).r,n2=texture(nhieu,xoay(1.1)*q*0.0190-vong(0.05)).r,van=pow(1.0-abs(n-n2)*1.9,5.0);
	o=quang((1.0-smoothstep(0.88,1.05,x))*(0.30+0.28*n+0.75*clamp(van,0.0,1.0)*smoothstep(0.12,0.7,x))*mat_nuoc,toi,giua,sang,0.56);
	for(float i=0.0;i<8.0;i+=1.0){if(i>=so_vong)break;float k=mix(fract(t+i/so_vong),clamp((t-0.02-0.08*i)/0.62,0.0,1.0),vao_ra),b=(x-mix(0.12,1.0,k))/(0.022+0.030*k);float e=exp(-b*b)*(0.45+0.9*n2)*mix(muot(0.0,0.12,k)*(1.0-muot(0.86,1.0,k)),1.0-muot(0.6,1.0,k)*0.6,vao_ra);o=tren(lop(e*1.05,toi,giua,sang,0.88),o);}
	o=tren(net_sang(abs(x-1.0)*R*0.7,0.8+1.2*n2,toi,giua,sang,0.95),o);
	if(nan_sang>0.0){float m=36.0,a=abs(fract(g/PI2*m+0.5)-0.5)*2.0,z=bam(mod(floor(g/PI2*m+0.5)+m,m)*3.1).x,e=(1.0-smoothstep(0.25,0.75,a))*smoothstep(0.52,0.68,x)*(1.0-smoothstep(0.80,1.02+0.22*z,x));o=tren(quang(e*nan_sang*0.95,toi,giua,sang,0.74),o);}
	if(cot_nuoc>0.0){float s=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+1.0);float k=mix(fract(t+z2.x),clamp((t-0.05-0.30*z2.x)/0.55,0.0,1.0),vao_ra),gg=z.x*PI2,y=4.0*k*(1.0-k)*cao_nuoc*(0.55+0.6*z2.y);vec2 c=vec2(cos(gg)*R*(0.15+0.45*k)*(0.5+0.6*z.y),sin(gg)*R*nghieng*0.35-y);vec2 e=p-c;s+=exp(-e.x*e.x*0.9-pow(e.y/(1.4+5.0*abs(1.0-2.0*k)),2.0))*sin(k*3.1416);}
		s=min(s*cot_nuoc,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.5)*s,s*0.88),o);}
	for(float i=0.0;i<10.0;i+=1.0){if(i>=so_sao)break;vec2 z=bam(i*3.3+2.0);float gg=(i+0.6*z.x)/so_sao*PI2,nh=pow(0.5+0.5*sin(PI2*(t+i*0.38)),1.5);float s=min(sao4(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.62+0.36*z.y),2.0)*nh,1.0);vec3 m=mix(mau_hai,giua,step(0.6,z.x)*0.7);o=cong(o,vec4(mix(m,vec3(1.0),s*0.75)*s,s*0.8));}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=z.x*PI2;s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.3+0.7*z.y)+vec2(0.0,k*26.0),1.1+1.4*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
