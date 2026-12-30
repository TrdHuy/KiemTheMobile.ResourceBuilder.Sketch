shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lốc xoáy hình phễu: các vòng gió dâng lên, bụi cuộn dưới chân. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh_day : hint_range(8.0, 90.0, 1) = 34.0; // Bán kính đáy
uniform float ban_kinh_mieng : hint_range(15.0, 140.0, 1) = 66.0; // Bán kính miệng
uniform float cao_loc : hint_range(40.0, 240.0, 1) = 170.0; // Chiều cao
uniform float nghieng : hint_range(0.15, 0.8, 0.01) = 0.34; // Độ nghiêng
uniform float so_vong : hint_range(3.0, 9.0, 1) = 6.0; // Số vòng gió
uniform float day_vong : hint_range(0.5, 8.0, 0.1) = 3.0; // Vòng gió dày
uniform float than_loc : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân lốc
uniform float bui_day : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi dưới chân
uniform float set_trong : hint_range(0.0, 1.5, 0.01) = 0.0; // Sét bên trong
uniform float manh_vun : hint_range(0.0, 2.0, 0.01) = 0.8; // Mảnh vụn cuốn theo
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.36, 0.44, 0.30); // Màu đậm
uniform vec3 giua : source_color = vec3(0.74, 0.82, 0.52); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 1.0, 0.86); // Màu sáng
group_uniforms;

uniform vec3 mau_chan : source_color = vec3(0.86, 0.88, 0.40); // Màu dưới chân
float rong(float h){return mix(ban_kinh_day,ban_kinh_mieng,pow(clamp(h,0.0,1.0),1.45));}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.20,0.68),vao_ra),H=cao_loc*mix(1.0,ra(t/0.30),vao_ra);vec4 o=vec4(0.0),truoc=vec4(0.0);
	float lac=sin(PI2*(t+(-p.y/cao_loc)*0.5))*4.0*smoothstep(0.0,H,-p.y);p.x-=lac;
	// bụi cuộn quanh chân
	vec2 q=p/vec2(1.0,nghieng+0.10);float r=length(q),nb=texture(nhieu,vec2(atan(q.y,q.x)*0.4775-t,r*0.010)).r;
	float d0=(r-ban_kinh_day*1.05)/(ban_kinh_day*0.42),bu=exp(-d0*d0)*(0.45+0.95*nb);o=quang(clamp(bu*bu,0.0,1.1)*bui_day*0.95,mau_chan*0.45,mau_chan,mix(mau_chan,vec3(1.0),0.6),0.62);
	// thân trong mờ
	float h=-p.y/H,Rh=rong(h),x=p.x/Rh,ax=asin(clamp(x,-1.0,1.0)),nt=texture(nhieu,vec2(ax*0.16-t,h*2.6+ax*0.30-cos(ax)*0.22)).r;
	float th=(1.0-smoothstep(0.86,1.04,abs(x)))*smoothstep(-0.10,0.12,h)*(1.0-smoothstep(0.45,1.02,h))*(0.14+0.26*pow(min(abs(x),1.0),2.0)+0.95*smoothstep(0.46,0.72,nt));
	o=tren(quang(th*than_loc,toi,giua,sang,0.44),o);
	// vòng gió: vòng i ở t = 1 trùng vòng i + 1 ở t = 0
	for(float i=0.0;i<9.0;i+=1.0){if(i>=so_vong)break;
		float hi=(i+t)/so_vong,R=rong(hi),mo=smoothstep(0.0,0.14,hi)*(1.0-smoothstep(0.80,1.0,hi));vec2 u=(p+vec2(0.0,hi*H))/vec2(1.0,nghieng);float ru=length(u),gu=atan(u.y,u.x);
		float s=fract(-gu/PI2+t*2.0+hi*2.6),s2=fract(s+0.5),dd=smoothstep(0.35,0.86,s)*(1.0-smoothstep(0.86,1.0,s))+0.65*smoothstep(0.55,0.88,s2)*(1.0-smoothstep(0.88,1.0,s2)),b=(ru-R)/(day_vong*(0.35+dd));
		float soi=0.0;for(float j=-1.0;j<2.0;j+=2.0){float bj=(ru-R*(1.0+0.09*j)-j*2.0*sin(gu*2.0+t*PI2))/(0.7+0.9*dd);soi+=exp(-bj*bj)*dd*0.75;}
		vec4 v=tren(quang(min(exp(-b*b)*(0.18+0.95*dd)+soi,1.1),toi,giua,sang,0.80),vec4(giua,1.0)*exp(-b*b*0.10)*0.16*(0.4+dd))*mo;
		if(u.y<0.0)o=tren(v*0.70,o);else truoc=tren(v,truoc);}
	if(set_trong>0.0){float k=floor(t*4.0);float d=tia_set_d(p,vec2((bam(k+3.0).x-0.5)*30.0,-H*0.92),vec2(0.0,4.0),k*3.0,15.0);o=tren(net_sang(d,1.2,toi,giua,sang,1.0)*min(set_trong,1.0),o);}
	o=tren(truoc,o);
	if(manh_vun>0.0){float s=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong*5.0),z2=bam(i*2.3+8.0);float hi=fract(z.x+t),gg=(z.y+t*2.0)*PI2+hi*3.0,R=rong(hi)*(0.85+0.4*z2.x);s+=dom(p-vec2(cos(gg)*R,sin(gg)*R*nghieng-hi*H),0.9+1.3*z2.y)*sin(hi*3.1416);}
		s=min(s*manh_vun,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
