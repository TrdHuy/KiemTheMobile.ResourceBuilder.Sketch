shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đám bụi lửa bung ra: lõi trắng vỡ thành đốm sáng, vòng tơ vàng, hai cánh bụi đỏ chéo, rồi lắng thành than hồng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 58.0; // Bán kính
uniform float hat_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm sáng
uniform float bui_min : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi mịn
uniform float canh_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh bụi đỏ
uniform float vong_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng tơ
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.72, 0.12, 0.03); // Màu bụi đỏ
uniform vec3 giua : source_color = vec3(1.0, 0.58, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.94, 0.62); // Màu sáng
group_uniforms;

// lưới chấm: mỗi ô một chấm lệch ngẫu nhiên; trả về độ sáng, md là mật độ
float cham(vec2 p,float o_,float co,float k,float md){vec2 c=floor(p/o_);float s=0.0;for(float y=-1.0;y<2.0;y+=1.0)for(float x=-1.0;x<2.0;x+=1.0){vec2 i=c+vec2(x,y);float m=(i.x+60.0)*1.7+(i.y+60.0)*211.3+k;vec2 z=bam(m),z2=bam(m+0.7);if(z2.x<md){vec2 d=p-(i+0.15+z*0.7)*o_;s+=exp(-dot(d,d)/(co*co*(0.4+0.9*z2.y)));}}return s;}
void fragment(){
	vec2 p=diem(UV);float bung=0.26+0.74*ra(t/0.50),R=ban_kinh*bung,tat=1.0-smoothstep(0.42,0.98,t),r=length(p)/R;vec2 q=p/bung;vec4 o=vec4(0.0);
	float n1=texture(nhieu,p*0.010).r,n2=texture(nhieu,p*0.027+0.3).r,nx=n1*0.55+n2*0.45;
	// sương lửa tròn, mềm, rỗng dần ở giữa
	float s=exp(-pow(max(r-0.30,0.0)*1.45,2.0)*1.6)*(1.0-0.35*smoothstep(0.2,0.7,t)*exp(-r*r*5.0))*(0.62+0.6*nx)*tat;o=vec4(mix(mix(giua,toi,0.45),mix(giua,toi,0.75),smoothstep(0.2,0.8,t)),0.72)*s*0.46*suong;
	// hai cánh bụi đỏ xòe theo đường chéo
	vec2 c=xoay(0.62)*p/R;float cb=exp(-pow(c.y*2.1,2.0))*smoothstep(0.55,0.95,abs(c.x))*(1.0-smoothstep(1.15,1.62,abs(c.x)))*smoothstep(0.06,0.18,t)*(1.0-smoothstep(0.30,0.62,t)),b=min(cham(p,3.4,1.0,7.0,0.80),1.0)*cb*canh_bui;o=cong(o,vec4(toi*1.25*b,b*0.8));
	// vòng tơ vàng méo, tan sớm
	float vt=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+9.0);vec2 u=xoay(z.x*3.0)*p/(R*vec2(0.84+0.10*z.y,0.66+0.20*z.x));float k=length(u)+(nx-0.5)*0.16-1.0;vt+=exp(-pow(k*R/1.5,2.0));}
	vt=min(vt,1.0)*(1.0-smoothstep(0.16,0.40,t))*vong_to;o=cong(o,vec4(mix(giua,sang,0.4)*vt,vt*0.7)*0.8);
	// bụi mịn cam khắp quả cầu
	float bm=min(cham(q,4.6,0.95/bung,3.0,0.62),1.0)*(1.0-smoothstep(0.70,1.12,r))*tat*bui_min;o=cong(o,vec4(mix(giua,toi,smoothstep(0.35,0.85,t)*0.6)*bm,bm*0.75)*0.85);
	// đốm sáng kết chùm, trắng lúc đầu rồi nguội
	float ch=smoothstep(0.44,0.55,nx),h=min(cham(q,6.2,2.3/bung,11.0,0.55),1.0)*ch*(1.0-smoothstep(0.62,1.05,r))*(1.0-smoothstep(0.28,0.72,t))*hat_sang;o=cong(o,vec4(mix(vec3(1.0,1.0,0.92),mix(giua,sang,0.4),smoothstep(0.1,0.5,t))*h,h*0.9));
	// lõi chớp
	float l=exp(-dot(p,p)/(220.0*(0.5+t*2.0)))*(1.0-smoothstep(0.08,0.26,t));o=cong(o,vec4(vec3(1.0,0.98,0.86),0.9)*min(l*1.4,1.0));
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
