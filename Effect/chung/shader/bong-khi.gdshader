shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bong bóng khí: các vòng cầu trong suốt nở và chồng lên nhau, đứng riêng hoặc nổi trên một đĩa sáng. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 58.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 1.0; // Độ nghiêng
uniform float so_bong : hint_range(2.0, 12.0, 1) = 7.0; // Số bong bóng
uniform float co_bong : hint_range(0.1, 0.8, 0.01) = 0.4; // Cỡ bong bóng
uniform float ruot : hint_range(0.0, 1.5, 0.01) = 0.5; // Ruột bong bóng
uniform float dia : hint_range(0.0, 2.0, 0.01) = 0.0; // Đĩa sáng
uniform float hai_mau : hint_range(0.0, 1.0, 0.01) = 0.7; // Xen màu thứ hai
uniform float chop_sao : hint_range(0.0, 2.0, 0.01) = 0.0; // Chớp sao lúc nổ
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.23, 0.10, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(0.61, 0.36, 0.94); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 0.88, 1.00); // Màu sáng
uniform vec3 mau_hai : source_color = vec3(0.88, 0.28, 0.85); // Màu thứ hai
group_uniforms;

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.05,0.55),vao_ra),R=ban_kinh,r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	if(dia>0.0){float n=texture(nhieu,q*0.006+vong(0.05)).r;o=quang((1.0-smoothstep(R*0.96,R*1.04,r))*(0.40+0.22*n+0.30*pow(clamp(r/R,0.0,1.0),6.0))*dia,toi,giua,sang,0.60);float b=0.55+0.45*sin(g+t*PI2);o=tren(net_sang(abs(r-R)*0.8,1.0+0.9*b,toi,giua,sang,1.0)*min(dia,1.0),o);o=tren(net_sang(abs(length(p/vec2(1.0,nghieng)-vec2(0.0,R*0.05))-R*0.95)*0.8,0.3,toi,giua,sang,0.6)*min(dia,1.0)*smoothstep(-0.2,0.5,sin(g)),o);}
	for(float i=0.0;i<12.0;i+=1.0){if(i>=so_bong)break;vec2 z=bam(i*3.7+hat_giong+1.0),z2=bam(i*5.3+2.0);float k=mix(fract(t+i/so_bong),clamp((t-0.10*z2.x)/0.80,0.0,1.0),vao_ra),gg=i*2.39996+hat_giong,xa=R*mix(0.62*sqrt((i+0.3)/so_bong),(0.20+0.42*z.y)*ra(k*1.2),vao_ra);vec2 c=vec2(cos(gg),sin(gg))*xa;float Rb=R*co_bong*(0.60+0.65*z.x)*mix(0.35+0.65*ra(k),0.55+0.45*ra(k*1.5),vao_ra);
		float hien=mix(sin(k*3.1416),1.0-muot(0.55,1.0,k),vao_ra);vec2 e=q-c;float d=length(e),x=d/Rb;vec3 m=mix(giua,mau_hai,step(0.5,z2.y)*hai_mau),m0=m*0.42,m2=mix(m,vec3(1.0),0.65);
		float a=(1.0-smoothstep(0.96,1.03,x))*(0.14+0.55*x*x*x*x)*ruot;o=tren(vec4(mix(m0,m,0.75)*a,a*0.75)*hien,o);o=tren(net_sang(abs(d-Rb)*mix(1.0,nghieng,0.5),0.8,m0,m,m2,1.0)*hien,o);float lo=exp(-dot(e/Rb-vec2(0.42,-0.50),e/Rb-vec2(0.42,-0.50))*22.0)*hien*0.8;o=cong(o,vec4(vec3(lo),lo*0.6));}
	if(chop_sao>0.0){float no=ra(t/0.28),mo=(1.0-muot(0.28,0.58,t))*muot(-0.02,0.05,t),d=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 e=abs(xoay(i*0.7854+0.2)*p),w=vec2(1.0,R*(0.42+0.12*mod(i,2.0))*no);d+=exp(-e.x*e.x*0.55*(1.0+8.0*e.y/w.y))*(1.0-smoothstep(0.55,1.7,e.y/w.y));}d=min((d+exp(-dot(p,p)/(R*R*0.05))*1.3)*chop_sao,1.0)*mo;o=tren(vec4(mix(sang,vec3(1.0),0.6)*d,d*0.92),o);}
	if(sao>0.0){float s=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+4.0),z2=bam(i*4.7+6.0);float gg=z.x*PI2,xa=R*(0.25+0.95*z.y)*mix(1.0,ra(t/0.7),vao_ra),nh=mix(pow(0.5+0.5*sin(PI2*(t+z2.x)),2.0),1.0-muot(0.45+0.4*z2.x,1.0,t),vao_ra);s+=sao4(p-vec2(cos(gg),sin(gg)*nghieng)*xa,0.6+0.9*z2.y)*nh;}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
