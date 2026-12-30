shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu linh khí nhỏ trên đầu, có vòng khí cuộn, vành lan và sao rơi bên dưới. Lặp được.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(6.0, 40.0, 1) = 14.0; // Bán kính
uniform float khi_cuon : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí cuộn bên trong
uniform float vanh_lan : hint_range(0.0, 2.0, 0.01) = 0.8; // Vành lan
uniform float vong_dia : hint_range(0.0, 2.0, 0.01) = 0.0; // Vòng đĩa
uniform float nghieng : hint_range(0.2, 1.0, 0.01) = 0.72; // Độ nghiêng vòng đĩa
uniform float sao_roi : hint_range(0.0, 2.0, 0.01) = 0.0; // Sao rơi bên dưới
uniform float cao_roi : hint_range(20.0, 140.0, 1) = 64.0; // Quãng rơi
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.50, 0.40); // Màu đậm
uniform vec3 giua : source_color = vec3(0.80, 0.90, 0.70); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.94); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float r=length(p),g=atan(p.y,p.x),R=ban_kinh;vec4 o=vec4(0.0);
	float hq=exp(-max(r-R*0.7,0.0)/(R*0.50))*hao_quang*(0.50+0.10*sin(t*PI2));o=vec4(giua*hq*0.8,hq*0.42);
	for(float i=0.0;i<2.0;i+=1.0){float v=fract(t+i*0.5),b=(r-R*(0.9+1.25*v))/(R*0.10);o=tren(lop(exp(-b*b)*sin(v*3.1416)*vanh_lan*0.9,toi,giua,sang,0.62),o);}
	if(vong_dia>0.0){for(float i=0.0;i<3.0;i+=1.0){vec2 u=p/vec2(1.0,nghieng);float ru=length(u),gu=atan(u.y,u.x),Ri=R*(1.55-0.42*i),s=fract(-gu/PI2+t*(i+1.0)+i*0.37),s2=fract(s*2.0),dd=smoothstep(0.1,0.8,s2)*(1.0-smoothstep(0.84,1.0,s2)),b=(ru-Ri)/(R*(0.05+0.10*dd));
		o=tren(lop(exp(-b*b)*(0.55+0.55*dd)*vong_dia,toi,giua,sang,0.86),o);}}
	vec2 k=xoay(t*PI2)*p/R;float n=texture(nhieu,k*0.16+0.37).r,xo=0.5+0.5*cos(atan(k.y,k.x)*2.0+length(k)*4.2),than=1.0-smoothstep(0.88,1.05,r/R),e=0.30+0.55*xo*smoothstep(0.05,0.5,r/R)+0.55*(1.0-smoothstep(0.0,0.45,r/R))+(n-0.5)*0.8;
	o=tren(vec4(tong(clamp(e,0.0,1.0),toi,giua,sang),0.92)*than*min(khi_cuon,1.0),o);
	float lo=exp(-dot(p/R-vec2(0.30,-0.34),p/R-vec2(0.30,-0.34))*9.0)*than*0.7;o=cong(o,vec4(vec3(lo),lo*0.5));
	if(sao_roi>0.0){float s=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.7+1.0),z2=bam(i*2.1+5.0);float v=fract(z.x+t);vec2 e2=abs(p-vec2((z.y-0.5)*R*3.2,R*1.2+v*cao_roi));float nh=sin(v*3.1416)*(0.55+0.45*sin(PI2*(t*2.0+z2.x)));s+=(exp(-dot(e2,e2)*0.45)+0.85*exp(-e2.x*1.1-e2.y*0.16)+0.85*exp(-e2.y*1.1-e2.x*0.16))*nh*(0.5+0.6*z2.y);}
		s=min(s*sao_roi,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.75));}
	COLOR=cuoi(o)*COLOR.a;
}
