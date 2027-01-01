shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Phân thân: bóng người vàng trong quả cầu, vòng kim quang có nan sáng nở ra, bóng người tan thành bụi rồi chỉ còn vành mảnh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 120.0, 1) = 92.0; // Bán kính cuối
uniform float co_nguoi : hint_range(0.4, 2.0, 0.01) = 1.5; // Cỡ bóng người
uniform float nguoi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bóng người sáng
uniform float long_cau : hint_range(0.0, 2.0, 0.01) = 1.0; // Lòng cầu vàng
uniform float vanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành kim quang
uniform float nan_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Nan sáng
uniform float mep_xu : hint_range(0.0, 2.0, 0.01) = 1.0; // Mép khí xù

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.23, 0.05); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.66, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.60); // Màu sáng
uniform vec3 mau_vanh : source_color = vec3(0.66, 0.44, 0.30); // Màu vành
group_uniforms;

float mem(float a,float b){float h=clamp(0.5+0.5*(b-a)/2.6,0.0,1.0);return mix(b,a,h)-2.6*h*(1.0-h);}
float nguoi(vec2 p){p.x=abs(p.x);float d=length((p-vec2(0.0,-29.0))/vec2(0.86,1.0))-5.6;   // đầu, thân, tay, chân; nhỏ hơn 0 là trong người
	d=mem(d,doan(p,vec2(0.0,-19.0),vec2(0.0,-4.0))-7.6);d=mem(d,doan(p,vec2(8.0,-18.0),vec2(13.2,-6.0))-3.3);d=mem(d,doan(p,vec2(13.2,-6.0),vec2(12.6,5.0))-2.6);d=mem(d,doan(p,vec2(4.2,0.0),vec2(5.4,14.0))-4.7);return mem(d,doan(p,vec2(5.4,14.0),vec2(5.6,30.0))-3.4);}
void fragment(){
	vec2 p=diem(UV);float bu=ra(t/0.55),R=ban_kinh*(0.42+0.58*bu),r=length(p)/R,a=atan(p.y,p.x),hien=smoothstep(0.03,0.14,t),tat=1.0-smoothstep(0.80,1.0,t),mo=smoothstep(0.40,0.62,t);vec4 o=vec4(0.0);   // mo: lòng cầu rỗng dần
	float n1=texture(nhieu,p*0.014).r,n2=texture(nhieu,p*0.042).r,sg=texture(nhieu,vec2(a*0.6366,0.42)).r,nx=n1*0.5+n2*0.5;
	float mx=(1.0-smoothstep(1.00,1.12+0.26*sg,r))*smoothstep(0.96,1.02,r)*smoothstep(0.46,0.60,nx)*smoothstep(0.24,0.36,t)*(1.0-smoothstep(0.50,0.70,t));o=vec4(mix(toi,giua,0.35),0.7)*mx*mep_xu*0.75;
	float Rl=mix(1.0,0.66,smoothstep(0.22,0.45,t)),lc=(1.0-smoothstep(Rl*0.94,Rl,r))*(1.0-mo)*long_cau,tl=smoothstep(0.30,0.75,sg);o=tren(vec4(mix(toi,giua,smoothstep(0.15,0.85,nx)*0.6+tl*0.45*smoothstep(0.1,0.7,r)),0.82)*lc*(0.55+0.35*nx),o);
	// vành kim quang giữa hai vòng nét, sáng một phía như kim loại
	float mg=mix(0.66,0.90,smoothstep(0.55,0.95,t)),vk=smoothstep(mg-0.02,mg+0.02,r)*(1.0-smoothstep(0.95,0.99,r))*smoothstep(0.24,0.42,t)*vanh,bo=0.5+0.5*cos(a+2.2+t*1.5);o=tren(vec4(mix(toi*0.9,mau_vanh,0.45+0.75*bo),0.72)*vk*mix(0.72,0.45,smoothstep(0.6,0.9,t))*mix(1.0,smoothstep(0.25,0.6,bo),smoothstep(0.75,0.95,t)),o);
	float v1=exp(-pow((r-0.975)*R/1.4,2.0)),v2=exp(-pow((r-mg)*R/1.5,2.0))*smoothstep(0.22,0.36,t),v3=exp(-pow((r-1.035)*R/1.0,2.0))*0.5*mo,v=min((v1+v2+v3)*vanh,1.0);o=cong(o,vec4(mix(giua,sang,0.55+0.45*bo),0.85)*v*mix(1.0,0.55+0.4*bo,mo));
	// nan sáng đâm qua vành
	float g=PI2/12.0,k=mod(a+g*0.5,g)-g*0.5,d=abs(k)*r*R,na=exp(-d*d/(1.0+5.0*(1.0-smoothstep(0.0,0.24,abs(r-0.82)))))*(1.0-smoothstep(0.16,0.34,abs(r-0.84)))*smoothstep(0.22,0.34,t)*(1.0-smoothstep(0.55,0.80,t))*nan_sang;o=cong(o,vec4(mix(sang,vec3(1.0),0.6),0.85)*min(na,1.0));
	// bóng người: đặc rồi rã thành hạt từ ngoài vào
	float ng=nguoi((p-vec2(0.0,2.0))/co_nguoi)*co_nguoi,ra_=smoothstep(0.30,0.82,t),hat=smoothstep(0.32+0.46*ra_,0.40+0.50*ra_,texture(nhieu,p*0.075+0.1).r*0.65+n2*0.35),than=1.0-smoothstep(-1.2,1.0,ng+(nx-0.5)*3.0),m=than*mix(1.0,hat,smoothstep(0.18,0.36,t))*(1.0-smoothstep(0.82,0.94,t))*nguoi_sang;
	float hq=exp(-max(ng,0.0)*0.09)*(1.0-smoothstep(0.20,0.55,t))*nguoi_sang;o=cong(o,vec4(giua,0.6)*hq*0.9);float s=clamp(-ng/6.0,0.0,1.0);o=tren(vec4(mix(mix(giua,sang,0.35),mix(sang,vec3(1.0),0.55),s*(1.0-0.6*ra_)),0.95)*min(m,1.0),o);
	COLOR=cuoi(net_chung(o*hien*tat,1.0,1.0,1.0))*COLOR.a;
}
