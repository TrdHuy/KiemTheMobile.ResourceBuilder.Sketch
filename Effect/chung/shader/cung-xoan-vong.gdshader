shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bốn chùm cung bạc cuộn tròn quanh bóng người, đĩa cam xoay dưới chân nở ra, cuối chiêu viền nước loang mép.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 62.0; // Vành rộng
uniform float co_cuon : hint_range(12.0, 55.0, 1) = 45.0; // Cỡ cuộn
uniform float cung : hint_range(0.0, 2.0, 0.01) = 1.0; // Cung bạc
uniform float dia_cam : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa cam
uniform float bong_nguoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bóng người
uniform float vien_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Viền nước

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.42, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.46, 0.88, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 1.0, 0.84); // Màu sáng
uniform vec3 mau_dia : source_color = vec3(0.72, 0.36, 0.03); // Màu đĩa
uniform vec3 mau_nuoc : source_color = vec3(0.24, 0.66, 0.42); // Màu nước
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.04,0.16,t),s=ra((t-0.05)/0.80);vec4 o=vec4(0.0);vec2 d=(p-vec2(0.0,20.0))/vec2(1.0,0.60);float r=length(d),a=atan(d.y,d.x),R=ban_kinh*(0.72+0.66*s);
	// viền nước loang
	float n=min_hat(p/3.0),n2=may(p/7.0),tn=smoothstep(0.62,0.88,t);o=vec4(mix(mau_nuoc,vec3(0.60,0.96,0.74),smoothstep(0.58,0.80,n)),0.80)*smoothstep(R*0.84,R*0.96,r)*(1.0-smoothstep(R*1.10,R*1.42,r+(0.5-n2)*24.0+(0.5-n)*16.0))*0.76*tn*vien_nuoc;
	// đĩa cam rỗng giữa
	float m=smoothstep(R*0.62,R*0.70,r)*(1.0-smoothstep(R*0.98,R*1.02,r)),k=0.45+0.55*smoothstep(-0.4,0.8,sin(a+t*5.0+0.8));o=tren(vec4(mix(mau_dia*0.45,mau_dia,k),0.80)*m*0.58*(0.55+0.45*k)*hien*dia_cam,o);o=cong(o,vec4(mix(mau_dia,vec3(1.0,0.82,0.30),0.65),0.85)*(exp(-pow((r-R)/1.1,2.0))*k+0.8*exp(-pow((r-R*0.66)/1.2,2.0))*(1.0-0.6*k))*0.90*hien*dia_cam);
	// bóng người: hình khối đơn giản, nhòe thành dải ngang rồi tan
	float nh=smoothstep(0.26,0.42,t);vec2 q=p-vec2(0.0,-14.0);q.x/=1.0+2.8*nh;float ng=min(length(q-vec2(0.0,-25.0))-5.5,min(doan(vec2(abs(q.x),q.y),vec2(0.0,-15.0),vec2(4.5,4.0))-6.5,min(doan(vec2(abs(q.x),q.y),vec2(9.0,-14.0),vec2(13.0,5.0))-3.2,doan(vec2(abs(q.x),q.y),vec2(4.5,6.0),vec2(6.0,27.0))-4.2)));
	float an=(1.0-smoothstep(-1.5,1.5+5.0*nh,ng))*smoothstep(0.04,0.14,t)*(1.0-smoothstep(0.50,0.66,t))*bong_nguoi;o=tren(vec4(mix(giua,sang,0.35+0.35*smoothstep(-20.0,26.0,q.y))*(0.82+0.18*sin(p.y*0.7)),0.86)*an*mix(0.95,0.60,nh),o);
	// cung cuộn: bốn đến sáu tâm cuộn quanh vành, mỗi tâm nhiều cung lệch nhau
	float f=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong);float g=i/6.0*PI2+0.52+t*1.3,rr=co_cuon*(0.82+0.18*sin(g)+0.10*s);vec2 c=vec2(cos(g)*R*1.02,sin(g)*R*0.74-14.0);for(float j=0.0;j<6.0;j+=1.0){vec2 z2=bam(i*7.0+j*2.3+3.0);vec2 u=p-c-vec2((j-2.5)*2.7*cos(g),(z2.x-0.5)*5.0);float l=length(u/vec2(1.0,0.84))-rr*(1.0-0.045*j),b=mod(atan(u.y,u.x)-g-2.2+t*7.0*(cos(g)>0.0?1.0:-1.0)-j*0.12,PI2)/PI2,x=smoothstep(0.02,0.35,b)*(1.0-smoothstep(0.50,0.88,b));f+=exp(-pow(l/(0.55+1.1*x*z2.y),2.0))*x*(0.40+0.60*z2.y);}}
	o=cong(o,vec4(mix(giua,sang,min(f,1.0)),0.90)*min(f,1.0)*0.90*cung*hien*mix(1.0,0.72,smoothstep(0.6,1.0,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
