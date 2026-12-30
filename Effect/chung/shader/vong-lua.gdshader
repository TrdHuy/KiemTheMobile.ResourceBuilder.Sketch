shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng lửa trên mặt đất, lưỡi lửa dựng quanh vành. Có thể thêm vành lan ra, lửa ở giữa và các cầu lửa phóng lên. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 64.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.6; // Độ nghiêng
uniform float cao_lua : hint_range(10.0, 160.0, 1) = 70.0; // Chiều cao lửa
uniform float lua_truoc : hint_range(0.0, 1.0, 0.01) = 0.3; // Lửa phía trước
uniform float vanh_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành sáng
uniform float vanh_lan : hint_range(0.0, 2.0, 0.01) = 0.8; // Vành lan
uniform float khi_dat : hint_range(0.0, 2.0, 0.01) = 0.6; // Khí trên đất
uniform float lua_giua : hint_range(0.0, 2.0, 0.01) = 0.0; // Lửa ở giữa
uniform float so_cau : hint_range(0.0, 7.0, 1) = 0.0; // Số cầu lửa phóng lên
uniform float cao_cau : hint_range(40.0, 260.0, 1) = 170.0; // Tầm phóng
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.80, 0.24, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.62, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.62); // Màu sáng
group_uniforms;

// ngọn lửa mềm: e là độ đặc, nong là độ nóng (0 đỏ sẫm, 1 trắng vàng)
vec4 lua_mem(float e,float nong,float duc){float a=smoothstep(0.02,0.62,e)*duc;vec3 c=mix(mix(toi,giua,smoothstep(0.08,0.46,nong)),sang,smoothstep(0.52,0.98,nong));return vec4(c*a,a*0.88);}
// lưỡi lửa mọc từ điểm trên vành ở góc g; yv là độ cao chân lửa
float luoi(vec2 p,float yv,float g,float H){float h=(yv-p.y)/H,n=texture(nhieu,vec2(g*0.4775*2.0,(yv-p.y)*-0.0062+t)).r,n2=texture(nhieu,vec2(g*0.4775*5.0+0.3,(yv-p.y)*-0.0140+t*2.0)).r;float tam=0.35+1.05*n;return smoothstep(-0.10,0.06,h)*(1.0-smoothstep(tam*0.10,tam,h))*(0.15+1.05*smoothstep(0.32,0.70,n2));}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.12,0.66),vao_ra),no=mix(1.0,0.45+0.55*ra(t/0.35),vao_ra),R=ban_kinh*no,H=cao_lua*mix(1.0,ra(t/0.4),vao_ra);
	vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	float n=texture(nhieu,vec2(g*0.4775*2.0+t,r*0.012)).r;
	float kd=exp(-pow((r-R*0.95)/(R*0.40),2.0))*(0.35+0.95*texture(nhieu,q*0.010+vong(0.05)).r);o=quang(kd*khi_dat*0.85,toi,giua,sang,0.55);
	if(vanh_lan>0.0){float v=fract(t),b=(r-R*(1.0+0.42*v)+(n-0.5)*R*0.10)/(R*0.055);o=tren(lop(exp(-b*b)*sin(v*3.1416)*vanh_lan*(0.2+1.0*n),toi,giua,sang,0.62),o);}
	float x=clamp(p.x/R,-1.0,1.0),s=sqrt(1.0-x*x),trong=1.0-smoothstep(1.0,1.05,abs(p.x)/R);
	float sau=luoi(p,-s*R*nghieng,atan(-s,x),H)*trong;o=tren(lua_mem(sau,sau*0.95+0.10,0.80),o);
	float b0=(r-R+(n-0.5)*R*0.12)/(R*0.075),vs=exp(-b0*b0)*(0.45+0.85*n)*vanh_sang;o=tren(lua_mem(vs,vs*0.90,0.88),o);
	if(lua_giua>0.0){float h=(R*nghieng*0.3-p.y)/(H*1.5),nx=texture(nhieu,vec2(p.x*0.011,p.y*0.006+t)).r*0.55+texture(nhieu,vec2(p.x*0.026+0.4,p.y*0.013+t*2.0)).r*0.45,e=exp(-pow(p.x/(R*0.52),2.0)*1.4)*smoothstep(-0.06,0.08,h)*(1.0-smoothstep(0.35,1.05,h))*smoothstep(0.40,0.66,nx);o=tren(lua_mem(e*lua_giua*1.1,e*1.1-0.35*h,0.85),o);}
	if(lua_truoc>0.0){float tr=luoi(p,s*R*nghieng,atan(s,x),H*lua_truoc)*trong;o=tren(lua_mem(tr,tr*0.95+0.10,0.80),o);}
	if(so_cau>0.0){for(float i=0.0;i<7.0;i+=1.0){if(i>=so_cau)break;vec2 z=bam(i*3.7+hat_giong*5.0+2.0);float s0=0.10+0.42*i/so_cau,k=clamp((t-s0)/0.42,0.0,1.0),gg=(i*0.618+0.1)*PI2;vec2 c=vec2(cos(gg),sin(gg)*nghieng)*R*0.86,u=p-c+vec2(0.0,cao_cau*(1.0-(1.0-k)*(1.0-k)));float co_=R*0.115*(0.8+0.5*z.y),mo=step(s0,t)*(1.0-muot(0.72,1.0,k))*step(k,0.999);
		float dk=u.y/(R*(0.25+0.95*k)),nd=texture(nhieu,vec2(p.x*0.02+z.x,p.y*0.009+t)).r,e=(1.0-smoothstep(0.2,1.0,abs(u.x+(nd-0.5)*co_)/co_))*smoothstep(-0.02,0.04,dk)*(1.0-smoothstep(0.25,1.0,dk))*(0.4+nd);o=tren(lua_mem(e,0.95-0.8*dk,0.85)*mo,o);
		float d=length(u)/co_;e=1.2*exp(-d*d*0.75)*mo;o=tren(quang(min(e,1.0),toi,giua,sang,0.95),o);}}
	if(bui_sang>0.0){float b=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong*7.0),z2=bam(i*5.1+4.0);float k=fract(z2.x+t),gg=z.x*PI2;b+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.7+0.4*z.y)+vec2(0.0,k*H*(0.6+0.7*z2.y)),1.1+1.3*z2.y)*sin(k*3.1416);}
		b=min(b*bui_sang,1.0);o=cong(o,vec4(mix(giua,sang,0.7)*b,b*0.6));}
	COLOR=cuoi(o*env)*COLOR.a;
}
