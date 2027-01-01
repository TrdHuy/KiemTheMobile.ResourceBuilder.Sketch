shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòng khói lửa xoáy sau lưng, nhiều chùm tơ lửa trắng viền đỏ bay quấn quanh người theo chiều sâu, chụm lại ở bên phải rồi lật sang bên trái, khép xuống ngang thân và mở ra lần nữa.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 100.0, 1) = 80.0; // Vòng tơ rộng
uniform float so_soi : hint_range(3.0, 14.0, 1) = 12.0; // Số sợi mỗi chùm
uniform float to_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ lửa
uniform float vong_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khói
uniform float dom_nong : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm nóng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.86, 0.10, 0.12); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.60, 0.32); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.99, 0.92); // Màu sáng
uniform vec3 mau_khoi : source_color = vec3(0.90, 0.45, 0.28); // Màu khói
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// một sợi lửa bay trên vòng tròn trong không gian: ng là độ ngửa của vòng, lac là góc lắc quanh nút chụm; trả về độ sáng, độ gần mắt
vec2 soi_lua(vec2 p,float A,float ng,float lac,float w,float day_,float dau){
	float c1=cos(lac*(1.0-w)),s1=sin(lac*(1.0-w)),c2=cos(lac*w),s2=sin(lac*w);vec2 q=p-vec2(A*0.96,0.0);q=vec2(q.x*c1+q.y*s1,-q.x*s1+q.y*c1)+vec2(A*0.96,0.0);q-=vec2(-A*0.96,0.0);q=vec2(q.x*c2-q.y*s2,q.x*s2+q.y*c2)+vec2(-A*0.96,0.0);
	float B=A*sin(ng);B=(B<0.0?-1.0:1.0)*max(abs(B),1.2);vec2 e=q/vec2(A,B);float l=length(e),k=max(abs(l-1.0)*l/max(length(e/vec2(A,B)),0.0001),abs(q.x)-A),g=atan(e.y,e.x);   // g>0 là nửa trước mặt người xem
	float s=exp(-k*k/(day_*day_))+0.22*exp(-k/(day_*3.2)),giua_=pow(abs(sin(g-dau)),2.6);return vec2(s*(0.10+1.15*giua_),0.5+0.5*sin(g));
}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,2.0);float hien=smoothstep(-0.02,0.12,t),tat=1.0-smoothstep(0.86,1.0,t),r=length(p*vec2(1.0,0.94)),g=atan(p.y,p.x);vec4 o=vec4(0.0);
	// vòng khói: nhiều lớp vành mỏng xoáy, ruột rỗng co dần
	vec2 u=xoay(r*0.012-t*2.4)*(p/max(r,1.0));float R=ban_kinh*mix(0.66,0.56,t),ri=ban_kinh*mix(0.42,0.26,smoothstep(0.05,0.8,t)),n=may(u*2.3+vec2(r/34.0+4.0,t*1.6)),van=min_hat(vec2(r/3.6-t*5.0,u.x*1.4+9.0))*0.6+min_hat(vec2(r/7.5+t*3.0,u.y*1.6+30.0))*0.4,mo=mix(smoothstep(0.42,0.66,may(u*1.3+3.0)),1.0,smoothstep(0.10,0.34,t));
	float v=smoothstep(ri*0.72,ri*1.35,r+(n-0.5)*12.0)*(1.0-smoothstep(R*0.92,R*1.36,r+(n-0.5)*20.0));o=vec4(mau_khoi*0.8,0.5)*exp(-pow(r/(ban_kinh*0.98),4.0))*(0.12+0.40*n)*smoothstep(ri*0.7,ri*1.5,r)*hien*tat*vong_khoi;o=tren(vec4(mix(mau_khoi,giua,van),0.78)*v*(0.26+0.72*smoothstep(0.25,0.72,van))*mix(0.40,0.84,mo)*mo*hien*tat*vong_khoi,o);
	float vm=exp(-pow((r-ri*1.38)/2.3,2.0))*(0.35+0.65*smoothstep(0.3,0.7,n));o=cong(o,vec4(giua,0.70)*vm*smoothstep(0.30,0.60,t)*0.66*tat*vong_khoi);
	// khói vút khỏi đỉnh
	float dn=exp(-pow((p.x+10.0*sin(t*4.0))/(ban_kinh*0.24),2.0))*smoothstep(-ban_kinh*1.25,-ban_kinh*0.75,p.y)*smoothstep(-ban_kinh*0.35,-ban_kinh*0.62,p.y);o=cong(o,vec4(mau_khoi,0.5)*dn*n*0.62*hien*tat*vong_khoi);
	float dm=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong+2.0);float a=i*1.7+z.x-t*2.2;vec2 e=p-vec2(cos(a),sin(a))*mix(ri*1.4,R,z.y);dm+=exp(-dot(e,e)/(40.0+60.0*z.x));}o=cong(o,vec4(1.0,0.72,0.36,0.72)*min(dm,1.0)*v*mo*0.60*hien*tat*dom_nong);
	// tơ lửa: ba chùm, độ ngửa mở - khép - mở, nút chụm chuyển từ phải sang trái
	float w=smoothstep(0.36,0.62,t),m1=cos(t*3.6),k=0.0,vi=0.0;for(float j=0.0;j<3.0;j+=1.0){float ng=j<1.0?0.52*m1+0.02:(j<2.0?-0.50*cos(t*3.6+0.22)+0.04:0.98-0.35*sin(t*3.1416));for(float i=0.0;i<14.0;i+=1.0){if(i>=so_soi)break;vec2 z=bam(i*2.7+j*17.0+hat_giong),z2=bam(i*4.9+j*7.0+3.0);bool loi=i<2.0&&j<2.0;if(loi){z=vec2(0.5,0.35+0.3*i);z2=vec2(0.36+0.28*i,0.5);}float A=ban_kinh*(j<2.0?0.94+0.10*z.x:0.80+0.035*z.x),lac=(z.y-0.5)*(j<2.0?0.30:0.05)+(j<1.0?0.04:-0.05);
			vec2 s=soi_lua(p,A,ng+(z2.x-0.5)*(j<2.0?0.17:0.08),lac,w,loi?1.7:0.55+1.3*z2.y*z2.y,(w-0.5)*(j<1.0?1.0:-0.8)+(z2.y-0.5)*0.7);float f=s.x*mix(j<2.0?0.55:0.22,1.0,s.y)*(j<2.0?loi?1.05:mix(0.22,1.0,z2.x*z2.x+0.25*z.x):0.42);k+=f;}}
	k*=7.2/max(so_soi,1.0);vi=1.0-exp(-k*0.95);float sg=smoothstep(0.62,1.55,k);vec3 m=mix(mix(toi,giua,smoothstep(0.24,0.86,k)),sang,sg);o=cong(o,vec4(toi,0.62)*(1.0-exp(-k*0.55))*0.55*hien*tat*to_lua);o=tren(vec4(m,0.96)*vi*0.96*hien*tat*to_lua,o);o=cong(o,vec4(sang,0.8)*smoothstep(1.3,2.6,k)*0.35*hien*tat*to_lua);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
