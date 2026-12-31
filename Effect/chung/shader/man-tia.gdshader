shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Màn sợi sáng dựng đứng quanh người, vòng sáng trượt lên dọc thân; có thể thêm đĩa sáng dưới chân và cầu sáng trên đỉnh. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float nua_rong : hint_range(8.0, 90.0, 1) = 40.0; // Nửa bề rộng
uniform float cao : hint_range(40.0, 260.0, 1) = 200.0; // Chiều cao
uniform float soi : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi sáng
uniform float mo_giua : hint_range(0.0, 1.0, 0.01) = 0.5; // Thưa ở giữa
uniform float so_vong : hint_range(0.0, 4.0, 1) = 2.0; // Số vòng trượt lên
uniform float ban_kinh : hint_range(10.0, 90.0, 1) = 34.0; // Bán kính vòng
uniform float dia_chan : hint_range(0.0, 1.5, 0.01) = 0.0; // Đĩa sáng dưới chân
uniform float ban_kinh_dia : hint_range(20.0, 110.0, 1) = 70.0; // Bán kính đĩa
uniform float cau_tren : hint_range(0.0, 1.5, 0.01) = 0.0; // Cầu sáng trên đỉnh
uniform float dai_luon : hint_range(0.0, 1.5, 0.01) = 0.0; // Dải lượn quanh thân
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.24, 0.42); // Màu đậm
uniform vec3 giua : source_color = vec3(0.36, 0.76, 0.80); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.98); // Màu sáng
uniform vec3 mau_vong : source_color = vec3(0.20, 0.68, 0.98); // Màu vòng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.12,0.68),vao_ra),H=cao*mix(1.0,0.3+0.7*ra(t/0.45),vao_ra),day_=cao*0.5,h=(day_-p.y)/H,x=p.x/nua_rong;vec4 o=vec4(0.0),truoc=vec4(0.0);
	if(dia_chan>0.0){vec2 d=(p-vec2(0.0,day_))/vec2(1.0,0.46);float r=length(d),R=ban_kinh_dia*mix(1.0,0.35+0.65*ra(t/0.6),vao_ra),n=texture(nhieu,d*0.010+vong(0.05)).r*0.6+texture(nhieu,d*0.026-vong(0.05)).r*0.4,b=(r-R*0.90)/(R*0.10);
		o=mem(((1.0-smoothstep(R*0.3,R,r+(n-0.5)*R*0.5))*(0.25+0.95*n)+0.75*exp(-b*b))*dia_chan,toi,mix(toi,giua,0.8),sang,0.64);o=tren(net_sang(abs(r-R*0.90),0.9,toi,giua,sang,0.8)*min(dia_chan,1.0),o);}
	// sợi sáng: hai lớp cột, mỗi cột dài ngắn và sáng khác nhau, sáng chạy dọc lên
	float dung=smoothstep(-0.01,0.10,h)*(1.0-smoothstep(0.62,1.0,h)),ngang=1.0-smoothstep(0.80,1.02,abs(x)),giua_=mix(1.0,0.35+0.65*x*x,mo_giua);
	float a1=texture(nhieu,vec2(p.x*0.017+0.1,h*0.12+t)).r,a2=texture(nhieu,vec2(p.x*0.050+0.6,h*0.20+t)).r,e=smoothstep(0.32,0.74,a1*0.5+a2*0.5);
	o=tren(mem((0.16+0.85*e)*dung*ngang*giua_*soi,toi,giua,sang,0.62),o);
	float v=0.0,vq=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+1.0),z2=bam(i*4.9+6.0);float xx=(fract(i*0.618+0.05*z.x)*2.0-1.0)*0.94,dx=abs(p.x-xx*nua_rong),k=fract(z2.x+t),c=mix(0.08,0.92,k),w=0.16+0.18*z.y,s=exp(-pow((h-c)/w,2.0))*sin(k*3.1416)*mix(1.0,0.35+0.65*xx*xx,mo_giua);v+=(1.0-smoothstep(0.35,1.25,dx))*s;vq+=exp(-dx*dx*0.10)*s;}
	o=tren(mem(min(vq,1.0)*0.55*soi*dung,toi,giua,sang,0.6),o);v=min(v*soi,1.0)*dung;o=tren(vec4(mix(sang,vec3(1.0),0.35)*v,v*0.85),o);
	for(float i=0.0;i<4.0;i+=1.0){if(i>=so_vong)break;float k=fract(t+i/so_vong),a=sin(k*3.1416);vec2 w=xoay((i-0.5)*0.16)*(p-vec2(0.0,day_-cao*(0.10+0.58*k)))/vec2(1.0,0.36);float r=length(w),g=atan(w.y,w.x),lo=0.55+0.45*sin(g*2.0+t*PI2+i*2.0);
		vec4 q=net_sang(abs(r-ban_kinh)*0.62,0.9+0.5*lo,mau_vong*0.4,mau_vong,mix(mau_vong,vec3(1.0),0.75),1.0)*a*(0.45+0.55*lo);if(w.y<0.0)o=tren(q*0.6,o);else truoc=tren(q,truoc);}
	if(dai_luon>0.0)for(float i=0.0;i<2.0;i+=1.0){vec2 w=xoay(mix(0.55,-0.45,i))*(p-vec2(0.0,day_-cao*0.42))/vec2(1.0,0.36);float r=length(w),g=atan(w.y,w.x),s=fract(-g/PI2+t+i*0.5),dd=smoothstep(0.15,0.8,s)*(1.0-smoothstep(0.86,1.0,s)),b=(r-ban_kinh*1.35)/(1.2+3.2*dd);vec4 q=mem(exp(-b*b)*dd*dai_luon*1.15,mau_vong*0.4,mau_vong,mix(mau_vong,vec3(1.0),0.75),0.9);if(w.y<0.0)o=tren(q*0.6,o);else truoc=tren(q,truoc);}
	o=tren(truoc,o);
	if(cau_tren>0.0){float k=mix(1.0,muot(0.15,0.40,t),vao_ra);vec2 q=p-vec2(0.0,day_-H*0.86);float r=length(q),R=nua_rong*0.55+4.0;o=tren(mem(exp(-r*r/(R*R*1.6))*cau_tren*k,toi,mau_vong,sang,0.7),o);float l=exp(-r*r/(R*R*0.18))*k*min(cau_tren,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.7)*l,l*0.9),o);o=tren(net_sang(abs(r-R*0.95),0.8,toi,mau_vong,sang,0.85)*k*min(cau_tren,1.0),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*7.3+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t);s+=dom(p-vec2((fract(i*0.618)*2.0-1.0)*nua_rong*1.05,day_-k*cao*(0.5+0.45*z.y)),1.0+1.3*z2.y)*sin(k*3.1416);}s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.68));}
	COLOR=cuoi(o*env)*COLOR.a;
}
