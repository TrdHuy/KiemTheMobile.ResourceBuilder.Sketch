shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các đĩa khí nối nhau dâng lên từ vòng tàn lửa, có vệt trăng khuyết xoay và tia đứng.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(25.0, 110.0, 1) = 74.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.56; // Độ nghiêng
uniform float so_dia : hint_range(1.0, 4.0, 1) = 3.0; // Số đĩa
uniform float cao_dang : hint_range(20.0, 140.0, 1) = 86.0; // Quãng dâng
uniform float vong_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng tàn lửa
uniform float dia_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa khí
uniform float trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt trăng khuyết
uniform float tia_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia đứng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.16, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.72, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.78); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float env=bien(0.08,0.82),no=0.42+0.58*ra(t/0.7),R=ban_kinh*no;vec4 o=vec4(0.0);
	for(float i=0.0;i<4.0;i+=1.0){if(i>=so_dia)break;
		float k=clamp((t-0.10-0.10*i)/0.62,0.0,1.0),h=ra(k)*cao_dang*(1.0-0.28*i),hien=muot(0.0,0.18,k),Ri=R*(1.0-0.04*i);vec2 u=(p+vec2(0.0,h))/vec2(1.0,nghieng);float r=length(u),g=atan(u.y,u.x),x=r/Ri;
		float tr=1.0-smoothstep(Ri-1.0,Ri+1.0,r),v=texture(nhieu,vec2(r*0.020,g*0.4775+t*0.4)).r,e=tr*(0.14+0.42*x*x+0.18*v)*dia_khi;o=tren(quang(e,toi*0.8,toi*1.25,giua,0.56)*hien,o);o=tren(net_sang(abs(r-Ri),0.8,toi,giua,sang,0.95)*hien*min(dia_khi,1.0),o);
		if(i<0.5&&trang>0.0){float s=fract(-g/PI2+t*1.3),dd=smoothstep(0.42,0.90,s)*(1.0-smoothstep(0.93,1.0,s)),b=(r-Ri*0.62)/(1.0+Ri*0.06*dd);o=tren(lop(exp(-b*b)*dd*1.2*trang,toi,giua,vec3(1.0),0.95)*step(0.02,dd)*hien,o);}}
	if(tia_dung>0.0){float e=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*5.1+1.0);float gg=i/7.0*PI2+0.4;vec2 c=vec2(cos(gg),sin(gg)*nghieng)*R*0.62;float k=clamp((t-0.22-0.25*z.x)/0.55,0.0,1.0);vec2 u=p-c+vec2(0.0,cao_dang*(0.25+0.45*k));e+=exp(-u.x*u.x*0.55)*exp(-pow(u.y/(cao_dang*0.24),2.0))*sin(k*3.1416);}
		o=tren(quang(min(e,1.1)*tia_dung,toi,giua,sang,0.85),o);}
	if(vong_lua>0.0){vec2 u=p/vec2(1.0,nghieng);float r=length(u),g=atan(u.y,u.x),n=texture(nhieu,vec2(g*1.4324+t,r*0.030)).r,b=(r-R*1.03)/(R*0.075+1.0),e=exp(-b*b)*(0.35+1.1*smoothstep(0.32,0.68,n));o=tren(lop(e*vong_lua,toi,giua,sang,0.88),o);o=tren(net_sang(abs(r-R*1.03),0.6,toi,giua,sang,0.8)*min(vong_lua,1.0),o);
		float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*7.3+2.0),z2=bam(i*3.3+5.0);float gg=i*2.39996,k=fract(z2.x+t);s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.95+0.16*z.y)+vec2(0.0,k*26.0),1.0+1.4*z2.y)*sin(k*3.1416);}s=min(s*vong_lua,1.0);o=cong(o,vec4(sang*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
