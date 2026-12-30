shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Trận kinh văn nằm trên đất: hai vòng chữ phạn chạy ngược nhau, hai khung vuông xoay ở giữa, có thể thêm cột sáng và lửa quanh vành. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 140.0, 1) = 63.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.76; // Độ nghiêng
uniform float vong_chu : hint_range(0.0, 1.5, 0.01) = 1.0; // Vòng chữ
uniform float khung_vuong : hint_range(0.0, 1.5, 0.01) = 1.0; // Khung vuông xoay
uniform float nen_vanh : hint_range(0.0, 2.0, 0.01) = 0.9; // Nền vành
uniform float cot_sang : hint_range(0.0, 1.5, 0.01) = 0.0; // Cột sáng
uniform float cao_cot : hint_range(20.0, 200.0, 1) = 110.0; // Chiều cao cột sáng
uniform float lua_vanh : hint_range(0.0, 1.5, 0.01) = 0.0; // Lửa quanh vành
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.46, 0.28, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.74, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.72); // Màu sáng
group_uniforms;

// chữ phạn mô phỏng, bốn kiểu; e trong khoảng -1..1
float chu(vec2 e,float k){float d=doan(e,vec2(-0.72,-0.72),vec2(0.72,-0.72)),m=mod(k,4.0);
	if(m<0.5){d=min(d,doan(e,vec2(0.40,-0.72),vec2(0.30,0.85)));vec2 c=e-vec2(-0.20,0.02);d=min(d,max(abs(length(c)-0.36),c.x-0.22));}
	else if(m<1.5){vec2 c=e-vec2(0.02,-0.24),c2=e-vec2(0.02,0.42);d=min(d,max(abs(length(c)-0.33),-c.x-0.16));d=min(d,max(abs(length(c2)-0.36),-c2.x-0.10));}
	else if(m<2.5){d=min(d,doan(e,vec2(0.0,-0.72),vec2(0.0,0.10)));vec2 c=e-vec2(0.0,0.42);d=min(d,max(abs(length(c)-0.36),c.y-0.20));}
	else{d=min(d,doan(e,vec2(-0.42,-0.72),vec2(-0.46,0.30)));vec2 c=e-vec2(-0.10,0.34);d=min(d,max(abs(length(c)-0.36),-c.y-0.05));}
	return d;}
// vòng N chữ ở bán kính r, chữ lặp lại sau N/4 chữ nên xoay một phần tư vòng thì trùng hình
float vong_c(vec2 q,float r,float N,float co){float g=atan(q.y,q.x),o_=floor(g/PI2*N+0.5),gc=o_/N*PI2;vec2 u=vec2(cos(gc),sin(gc)),e=vec2(dot(q,vec2(-u.y,u.x)),dot(q,u)-r)/co;if(length(e)>1.8)return 99.0;return chu(vec2(-e.x,e.y),mod(o_+N*4.0,N*0.25))*co;}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.16,0.74),vao_ra),R=ban_kinh*mix(1.0,0.55+0.45*ra(t/0.40),vao_ra),quay=t*PI2*0.25;vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	float n=texture(nhieu,q*0.010+vong(0.05)).r,van=smoothstep(R*0.50,R*0.62,r)*(1.0-smoothstep(R*0.97,R*1.01,r));o=quang((van*(0.40+0.55*n)+0.35*exp(-pow((r-R)/(R*0.10),2.0)))*nen_vanh,toi,giua,sang,0.62);
	float dv=min(min(abs(r-R*0.98),abs(r-R*0.93)+0.3),min(abs(r-R*0.765),abs(r-R*0.555)+0.2));o=tren(net_sang(dv,0.45+R*0.004,toi,giua,sang,0.92),o);
	if(khung_vuong>0.0){vec2 a=abs(xoay(-quay)*q),b=abs(xoay(quay+0.785)*q);float d1=abs(max(a.x,a.y)-R*0.47),d2=abs(max(b.x,b.y)-R*0.33);o=tren(net_sang(min(d1,d2),0.6,toi,giua,sang,0.85)*min(khung_vuong,1.0),o);float d3=abs(max(a.x,a.y)-R*0.66);o=tren(net_sang(d3,0.4,toi,giua,sang,0.45)*min(khung_vuong,1.0),o);}
	if(vong_chu>0.0){float d=min(vong_c(xoay(-quay)*q,R*0.855,24.0,R*0.052),vong_c(xoay(quay)*q,R*0.660,20.0,R*0.050));o=tren(net_sang(max(d,0.0),0.30+R*0.0065,toi,giua,mix(sang,vec3(1.0),0.4),1.0)*min(vong_chu,1.0),o);}
	float cq=pow(0.5+0.5*cos(g*2.0-t*PI2),6.0)*van*0.30;o.rgb+=sang*cq*o.a;
	if(lua_vanh>0.0){float x=clamp(p.x/(R*1.04),-1.0,1.0),s=sqrt(1.0-x*x);vec4 f=vec4(0.0);for(float i=-1.0;i<2.0;i+=2.0){float yv=s*i*R*1.04*nghieng,gg=atan(s*i,x),h=(yv-p.y)/(R*0.62),nl=texture(nhieu,vec2(gg*0.4775*3.0,p.y*0.010+t)).r,e=smoothstep(-0.06,0.05,h)*(1.0-smoothstep(0.05,0.15+1.1*max(nl-0.35,0.0)*1.6,h))*(1.0-smoothstep(1.0,1.04,abs(p.x)/(R*1.04)));f=tren(vec4(mix(vec3(0.76,0.14,0.02),vec3(1.0,0.60,0.16),e*(1.0-h))*e*0.80,e*0.74),f);}o=tren(f*min(lua_vanh,1.0)*muot(0.10,0.35,t),o);}
	if(cot_sang>0.0){float x=p.x/(R*0.52),day_=sqrt(max(0.0,1.0-x*x))*R*0.52*nghieng,h=(day_-p.y)/(cao_cot*mix(1.0,ra(t/0.45),vao_ra)),vo=(1.0-smoothstep(0.94,1.02,abs(x)))*smoothstep(-0.01,0.03,h),v=texture(nhieu,vec2(asin(clamp(x,-1.0,1.0))*0.9+0.2,h*0.04+t*0.2)).r,e=vo*pow(max(1.0-h,0.0),0.8)*(0.22+0.45*pow(min(abs(x),1.0),4.0)+0.85*smoothstep(0.42,0.68,v));o=tren(quang(min(e*cot_sang,1.0),toi,giua,sang,0.66),o);}
	if(sao>0.0){float s=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*6.1+2.0+hat_giong),z2=bam(i*2.7+3.0);float gg=i*2.39996;vec2 e=abs(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.62+0.36*z.y));float nh=pow(0.5+0.5*sin(PI2*(t+z2.x)),3.0);s+=(exp(-dot(e,e)*0.35)+0.8*exp(-e.x*1.0-e.y*0.22)+0.8*exp(-e.y*1.0-e.x*0.22))*nh*(0.5+0.6*z2.y);}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
