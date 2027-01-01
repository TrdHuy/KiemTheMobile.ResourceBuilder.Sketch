shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vệt độc trên đất: vòng khí đứng lấm tấm, mặt đất vương đốm đen, nhân sáng loang ra, sao trắng lóe rồi khí tím bay ngang.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 120.0, 1) = 70.0; // Bán kính
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí đứng
uniform float dom_den : hint_range(0.0, 1.5, 0.01) = 1.0; // Đốm đen trên đất
uniform float nhan : hint_range(0.0, 2.0, 0.01) = 1.0; // Nhân sáng
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao trắng
uniform float dai_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải khí tím

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.0, 0.22, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.03, 0.74, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.93, 0.97, 1.0); // Màu sao
uniform vec3 mau_tim : source_color = vec3(0.18, 0.15, 0.32); // Màu dải khí
group_uniforms;

void fragment(){
	vec2 p=diem(UV),d=(p-vec2(0.0,34.0))/vec2(1.0,0.48);float hien=smoothstep(0.03,0.20,t),tat=1.0-smoothstep(0.72,1.0,t),r=length(d)/ban_kinh;vec4 o=vec4(0.0);
	float n1=texture(nhieu,p*0.015).r,n2=texture(nhieu,p*0.027).r,n3=texture(nhieu,d*vec2(0.050,0.060)).r,n4=texture(nhieu,d*vec2(0.061,0.073)+0.3).r;
	// đất: đốm đen thưa ra ngoài, dày dần vào tâm rồi thành mảng
	float lan=smoothstep(0.10,0.45,t),dd=smoothstep(0.63,0.71,max(n3,n4*1.02)+0.16*(1.0-r)*lan)*(1.0-smoothstep(0.75,1.22,r)),mang=(1.0-smoothstep(0.25,0.90,r+(0.5-n1)*0.8))*smoothstep(0.34,0.62,t);o=vec4(toi*0.14,1.0)*min(dd*0.72+mang*0.62,1.0)*dom_den*hien*tat;
	// nhân xanh trong đất
	float R=0.10+0.42*smoothstep(0.24,0.70,t),e=(1.0-smoothstep(R*0.5,R*1.25,r+(0.5-(n1*0.4+n2*0.6))*0.42))*smoothstep(0.22,0.36,t)*tat,lo=mix(1.0,smoothstep(0.42,0.62,n2),smoothstep(0.55,0.75,t));o=tren(vec4(mix(toi*1.6,giua*1.12,smoothstep(0.30,0.65,n2+0.25*(1.0-r/R))),0.92)*e*lo*nhan,o);
	// vòng khí đứng quanh người
	vec2 q=p+vec2(0.0,18.0);float a=atan(q.y,q.x),rr=length(q/vec2(1.0,0.94)),nv=texture(nhieu,vec2(a*0.4775+t*0.25,0.55)).r,v=exp(-pow((rr-ban_kinh*0.80)/(4.0+7.0*nv),2.0))*smoothstep(0.34,0.86,nv*0.75+n1*0.25)*hien*(1.0-smoothstep(0.58,0.86,t));o=cong(o,vec4(giua,0.65)*min(v*0.80*vong_khi,1.0));
	// dải khí tím bay ngang
	float k=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float y=p.y+20.0-i*9.0+z.x*8.0-14.0*sin(p.x*0.022+z.y*4.0+t*2.0),b=smoothstep(-1.0,-0.4,p.x/ban_kinh+z.x*0.4)*(1.0-smoothstep(0.55,1.0,p.x/ban_kinh-z.y*0.2));k+=exp(-y*y*0.55)*b;}
	k=min(k*dai_tim,1.0)*smoothstep(0.46,0.64,t)*(1.0-smoothstep(0.80,1.0,t));o=tren(vec4(mau_tim,1.0)*k*0.66,o);
	// sao trắng lóe quanh vòng
	float w=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+6.0);float g=z.x*PI2,s0=0.30+0.26*z2.x,b=smoothstep(s0,s0+0.06,t)*(1.0-smoothstep(s0+0.10,s0+0.28,t));vec2 c=p-vec2(cos(g)*0.84,sin(g)*0.74)*ban_kinh*(0.75+0.3*z.y)-vec2(0.0,6.0);w+=(dom(c,2.2+3.4*z2.y)*1.2+0.45*exp(-abs(c.x)*0.9-abs(c.y)*0.16)+0.45*exp(-abs(c.y)*0.9-abs(c.x)*0.16))*b;}
	w=min(w*sao,1.0);o=cong(o,vec4(mix(giua,sang,smoothstep(0.0,0.45,w))*w,w*0.85));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
