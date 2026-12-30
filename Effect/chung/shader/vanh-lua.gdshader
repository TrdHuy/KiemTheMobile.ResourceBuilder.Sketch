shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành đất bện xoắn đang cháy, lửa liếm lên và màn sáng dựng quanh người. Lặp được.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 58.0; // Bán kính
uniform float nghieng : hint_range(0.25, 1.0, 0.01) = 0.45; // Độ nghiêng
uniform float ben_xoan : hint_range(4.0, 30.0, 1) = 16.0; // Số mắt bện
uniform float nen_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Nền sáng
uniform float lua_chay : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa
uniform float cao_lua : hint_range(5.0, 70.0, 1) = 26.0; // Lửa cao
uniform float man_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Màn sáng
uniform float cao_man : hint_range(20.0, 200.0, 1) = 110.0; // Màn sáng cao
uniform float net_gio : hint_range(0.0, 2.0, 0.01) = 0.0; // Nét gió ngoài
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.55, 0.35, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.78, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.96, 0.75); // Màu sáng
uniform vec3 mau_lua : source_color = vec3(0.94, 0.35, 0.12); // Màu lửa
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x),R=ban_kinh;vec4 o=vec4(0.0),truoc=vec4(0.0);
	float n=texture(nhieu,vec2(g*0.4775+t,r*0.008)).r,nen=exp(-pow((r-R*0.72)/(R*0.24),2.0));o=quang(nen*(0.45+0.7*n)*nen_sang*0.85,toi,giua,sang,0.62);
	// màn sáng: vỏ trụ, sáng ở hai mép, vân dọc chạy ngang
	float x=p.x/(R*0.74),day_=sqrt(max(0.0,1.0-x*x))*R*0.74*nghieng,h=(day_-p.y)/cao_man,van=texture(nhieu,vec2(asin(clamp(x,-1.0,1.0))*0.42,0.7+0.05*sin(t*PI2))).r,v2=texture(nhieu,vec2(p.x*0.03,p.y*0.006+t)).r;
	float e=(1.0-smoothstep(0.96,1.02,abs(x)))*smoothstep(-0.01,0.04,h)*pow(max(1.0-h,0.0),1.1)*(0.12+0.38*pow(min(abs(x),1.0),4.0)+0.72*smoothstep(0.42,0.68,van)*(0.5+0.8*v2));o=tren(quang(e*man_sang,toi,giua,sang,0.66),o);
	// lửa: chồng nhiều lát vành nâng dần
	if(lua_chay>0.0){float a=0.0;for(float i=0.0;i<9.0;i+=1.0){float k=i/8.0;vec2 w=(p+vec2(0.0,k*cao_lua))/vec2(1.0,nghieng);float b=(length(w)-R*1.03)/(R*0.075);a=max(a,exp(-b*b)*(1.0-0.85*k)*smoothstep(0.20+0.32*k,0.55+0.22*k,texture(nhieu,vec2(w.x*0.0125,p.y*0.012+t)).r*0.55+texture(nhieu,vec2(w.x*0.031+0.4,p.y*0.024+t*2.0)).r*0.45));}
		vec4 l=lop(a*lua_chay*1.15,mau_lua*0.5,mau_lua,mix(giua,mau_lua,0.35),0.84);if(p.y<0.0)o=tren(l*0.8,o);else truoc=l;}
	// vành bện: hai sợi quấn nhau
	float bw=R*0.055,s1=sin(g*ben_xoan+t*PI2)*bw,d1=abs(r-R-s1),d2=abs(r-R+s1);
	vec4 ve=tren(net_sang(d1,1.3,toi,giua,sang,1.0),net_sang(d2,1.3,toi,mix(giua,mau_lua,0.45),sang,0.9));ve=tren(ve,net_sang(abs(r-R*0.86),0.8,toi,giua,sang,0.85));o=tren(ve,o);o=tren(truoc,o);
	if(net_gio>0.0)for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*5.1+3.0);vec2 w=xoay((z.x-0.5)*1.6)*(p+vec2(0.0,cao_man*0.40))/vec2(1.0,0.55+0.4*z.y);float Ri=R*(1.25+0.35*z.y),rw=length(w),s=fract(-atan(w.y,w.x)/PI2+t+i*0.21),dd=smoothstep(0.55,0.86,s)*(1.0-smoothstep(0.88,1.0,s)),b=(rw-Ri)/(0.6+2.4*dd);o=tren(lop(exp(-b*b)*dd,toi*0.6,mix(toi,giua,0.45),giua,0.62)*min(net_gio,1.0),o);}
	if(tan_lua>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=z.x*PI2;s+=dom(p-vec2(cos(gg)*R*1.05+sin(k*5.0+i)*4.0,sin(gg)*R*nghieng-k*cao_man*(0.5+0.5*z.y)),1.2+1.6*z2.y)*sin(k*3.1416);}
		s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
