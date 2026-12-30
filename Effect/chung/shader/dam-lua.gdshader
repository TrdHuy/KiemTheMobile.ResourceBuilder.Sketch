shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đám lửa cháy trên mặt đất, gốc tọa độ là chân lửa. "Bùng lên" cho lúc nổ, "Lụi dần" cho lúc tan; tắt cả hai thì cháy đều. Có thể thêm đất nứt, đá văng, vành quét và cầu lửa bay quanh.

group_uniforms Hinh;
uniform float nua_rong : hint_range(10.0, 110.0, 1) = 50.0; // Nửa bề rộng
uniform float cao : hint_range(30.0, 240.0, 1) = 130.0; // Chiều cao
uniform float thuon : hint_range(0.0, 1.0, 0.01) = 0.6; // Thuôn về ngọn
uniform float toi_lua : hint_range(0.2, 2.5, 0.01) = 1.2; // Lưỡi lửa tơi
uniform float bung_len : hint_range(0.0, 1.0, 1) = 0.0; // Bùng lên
uniform float lui_dan : hint_range(0.0, 1.0, 1) = 0.0; // Lụi dần
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float quang_dat : hint_range(0.0, 2.0, 0.01) = 0.8; // Quầng trên đất
uniform float tam_dat : hint_range(0.8, 3.0, 0.01) = 1.45; // Tầm vùng đất
uniform float nut_dat : hint_range(0.0, 1.5, 0.01) = 0.0; // Đất nứt
uniform float vanh_quet : hint_range(0.0, 1.5, 0.01) = 0.0; // Vành quét quanh
uniform float cau_quanh : hint_range(0.0, 5.0, 1) = 0.0; // Số cầu lửa bay quanh
uniform float da_vang : hint_range(0.0, 1.5, 0.01) = 0.0; // Đá văng
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.80, 0.14, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.50, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.93, 0.56); // Màu sáng
group_uniforms;

// ngọn lửa mềm: e là độ đặc, nong là độ nóng (0 đỏ sẫm, 1 trắng vàng)
vec4 lua_mem(float e,float nong,float duc){float a=smoothstep(0.02,0.62,e)*duc;vec3 c=mix(mix(toi,giua,smoothstep(0.08,0.46,nong)),sang,smoothstep(0.52,0.98,nong));return vec4(c*a,a*0.88);}
void fragment(){
	vec2 p=diem(UV);float hien=mix(1.0,muot(0.0,0.10,t)*(1.0-muot(0.62,1.0,t)),bung_len),con=mix(1.0,1.0-muot(0.55,1.0,t),lui_dan),lon=mix(1.0,0.35+0.65*ra(t/0.35),bung_len)*mix(1.0,1.0-0.62*muot(0.0,0.95,t),lui_dan);
	float W=nua_rong*mix(1.0,lon,0.75),H=cao*lon;vec4 o=vec4(0.0),truoc=vec4(0.0);
	vec2 q=p/vec2(1.0,0.46);float r=length(q),Rd=nua_rong*tam_dat*mix(1.0,lon,0.8);
	// đất nứt: ô đá sẫm, khe nứt nóng sáng dần về tâm
	if(nut_dat>0.0){vec2 w=q/(nua_rong*0.36),o_=floor(w),f=w-o_;float d1=9.0,d2=9.0;
		for(float i=-1.0;i<2.0;i+=1.0)for(float j=-1.0;j<2.0;j+=1.0){vec2 k=vec2(i,j),z=bam((o_.x+i)*7.0+(o_.y+j)*31.0+400.0);float d=length(k+0.15+0.7*z-f);if(d<d1){d2=d1;d1=d;}else if(d<d2)d2=d;}
		float mep=(texture(nhieu,q*0.012+0.2).r-0.5)*0.55,vung=1.0-smoothstep(0.72,1.0,r/(Rd*1.12)+mep),khe=1.0-smoothstep(0.03,0.17,d2-d1),nong=1.0-smoothstep(0.1,1.0,r/Rd);
		o=vec4(toi*0.30,1.0)*vung*0.50*min(nut_dat,1.0);o=tren(quang(khe*vung*(0.45+0.75*nong)*nut_dat,toi,giua,sang,0.85),o);}
	float qd=exp(-r*r/(Rd*Rd*0.42))*(0.6+0.7*texture(nhieu,q*0.007+vec2(0.0,t*0.3)).r);o=tren(quang(qd*quang_dat*0.80,toi,giua,sang,0.55),o);
	// thân lửa: nhiễu trôi lên, càng gần ngọn càng xé thành lưỡi
	float h=-p.y/H,v=1.0+0.5*hat_giong*0.01;
	float n1=texture(nhieu,vec2(p.x*0.0095+hat_giong*0.17,p.y*0.0050+t*0.55)).r,n2=texture(nhieu,vec2(p.x*0.0230+0.31+(n1-0.5)*0.10,p.y*0.0110+t*1.10)).r,n3=texture(nhieu,vec2(p.x*0.0480+0.7+(n2-0.5)*0.14,p.y*0.0230+t*2.0)).r,n=n1*0.42+n2*0.42+n3*0.16;
	float hh=clamp(h,0.0,1.0),be=W*mix(1.0,1.0-thuon*0.70,hh)*mix(0.74,1.0,smoothstep(-0.02,0.16,h)),x=(p.x+(n1-0.5)*W*1.0*hh*toi_lua)/be,xx=x*x;
	float day=smoothstep(-0.12*sqrt(max(1.0-xx,0.0))-0.03,0.03,h),e=(1.12-0.98*h-xx*(0.95-0.45*hh)+(n-0.5)*(1.3+1.9*hh)*toi_lua)*day*(1.0-smoothstep(0.95,1.30,h));
	float nong=0.90-0.92*pow(hh,0.75)-0.42*xx+(n1*0.25+n2*0.45+n3*0.30-0.5)*1.25;
	o=tren(lua_mem(e*0.95,nong,0.90),o);
	float lx=x*1.5,l=exp(-lx*lx)*exp(-pow((h-0.15)/0.20,2.0))*smoothstep(0.44,0.66,n2*0.5+n3*0.5)*loi_sang;l=min(l,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.45)*l,l*0.75)*0.80,o);
	// vành quét: một vòng nghiêng, sáng chạy quanh
	if(vanh_quet>0.0){for(float i=0.0;i<2.0;i+=1.0){vec2 u=xoay((i-0.5)*0.5)*(p+vec2(0.0,cao*(0.12+0.10*i)))/vec2(1.0,0.62);float Ri=nua_rong*(1.18-0.12*i),ru=length(u),s=fract(-atan(u.y,u.x)/PI2+t+i*0.5),dd=smoothstep(0.30,0.85,s)*(1.0-smoothstep(0.88,1.0,s)),b=(ru-Ri)/(0.9+2.2*dd);
		vec4 vq=lop(exp(-b*b)*dd*1.1,toi,giua,sang,0.92)*min(vanh_quet,1.0);if(u.y<0.0)o=tren(vq*0.6,o);else truoc=tren(vq,truoc);}}
	if(cau_quanh>0.0){for(float i=0.0;i<5.0;i+=1.0){if(i>=cau_quanh)break;for(float k=4.0;k>=0.0;k-=1.0){float g=(i/cau_quanh+t-k*0.030)*PI2;vec2 c=vec2(cos(g)*1.35,sin(g)*0.95)*nua_rong-vec2(0.0,cao*0.16);float d=length(p-c)/(nua_rong*(0.080-0.010*k));float e3=1.15*exp(-d*d*0.35)*(1.0-k*0.17);truoc=tren(quang(e3,toi,giua,sang,0.88),truoc);}}}
	if(da_vang>0.0){for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong*3.0),z2=bam(i*5.3+8.0);float s0=0.12*z2.x,s=clamp((t-s0)/(0.98-s0),0.0,1.0),vx=(z.x-0.5)*nua_rong*3.0,vy=cao*(0.65+0.75*z.y);vec2 c=vec2(vx*s,-vy*s*(1.55-s)*1.2-4.0),e4=xoay(z2.y*6.0+s*7.0*(z.x-0.5)*2.0)*(p-c);
		float co_=nua_rong*(0.035+0.055*z2.x),d=max(abs(e4.x)*0.95+abs(e4.y)*0.55,abs(e4.y))-co_,a=1.0-smoothstep(-0.7,0.7,d),kh=smoothstep(-co_,co_,e4.x-e4.y);float mo=step(s0,t)*(1.0-muot(0.65,1.0,s))*min(da_vang,1.0);
		float hq=exp(-max(d,0.0)/3.5)*0.45;truoc=tren(vec4(giua*hq,hq*0.5)*mo,truoc);truoc=tren(vec4(tong(0.15+0.75*kh,toi,giua,sang)*a,a*0.95)*mo,truoc);}}
	o=tren(truoc,o);
	if(tan_lua>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong*7.0),z2=bam(i*4.9+1.0);float k=fract(z2.x+t);s+=dom(p-vec2((z.x-0.5)*W*(1.5+0.8*k)+sin(k*6.0+i)*4.0,-H*(0.10+k*(0.55+0.65*z.y))),1.1+1.2*z2.y)*sin(k*3.1416);}
		s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*s,s*0.6));}
	COLOR=cuoi(o*hien*con)*COLOR.a;
}
