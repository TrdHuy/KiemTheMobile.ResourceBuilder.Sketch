shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khí cuộn quanh người: nét chổi vàng đỏ quét vòng dưới chân, bụi vàng dâng thành cột xòe trên đầu, trong lớp khí đỏ sẫm.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 84.0; // Bán kính
uniform float net_choi : hint_range(0.0, 2.0, 0.01) = 1.0; // Nét chổi
uniform float bui_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột bụi vàng
uniform float khi_do : hint_range(0.0, 2.0, 0.01) = 1.0; // Lớp khí đỏ
uniform float vong_dau : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí lúc đầu
uniform float soi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Sợi khí lượn

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.52, 0.10, 0.06); // Màu khí đỏ
uniform vec3 giua : source_color = vec3(0.96, 0.42, 0.12); // Màu nét chổi
uniform vec3 sang : source_color = vec3(1.0, 0.86, 0.12); // Màu nét sáng
uniform vec3 mau_bui : source_color = vec3(0.96, 0.66, 0.12); // Màu bụi
uniform vec3 mau_vong : source_color = vec3(0.88, 0.70, 0.80); // Màu vòng đầu
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.02,0.16,t),tat=1.0-smoothstep(0.58,0.88,t),R=ban_kinh*(0.86+0.14*ra(t/0.4));vec4 o=vec4(0.0);float r=length(p)/R;
	float n1=texture(nhieu,p*0.012+vec2(0.0,t*0.3)).r;float kd=(1.0-smoothstep(0.55,1.0,r))*smoothstep(0.18,0.40,t)*tat;o=vec4(toi*(0.8+0.5*n1),0.55)*kd*0.42*khi_do;
	// nét chổi: bó sợi trên vòng dẹt, nửa sau mờ, nửa trước rực
	vec2 q=(p-vec2(0.0,R*0.34))/vec2(1.0,0.50);float l=length(q)/R,a=atan(q.y,q.x),truoc=smoothstep(-0.55,0.45,q.y/R),so=texture(nhieu,vec2(a*0.31831-t*1.0,l*3.6+0.10*sin(a*2.0+1.0))).r,b=smoothstep(0.66,0.74,l+(so-0.5)*0.10)*(1.0-smoothstep(0.98,1.06,l-(so-0.5)*0.10)),x=b*smoothstep(0.36,0.56,so)*hien*tat*net_choi;
	float qt=smoothstep(-0.1,0.25,t*3.2-mod(a+2.8,PI2)/PI2);vec3 c=mix(giua,sang,smoothstep(0.42,0.12,t)*0.9+0.12*so);o=tren(vec4(mix(toi*1.3,c,truoc),0.92)*x*mix(0.42,0.92,truoc)*qt,o);
	// vòng khí hồng nhạt bung ở chân lúc đầu
	vec2 e=(p-vec2(0.0,R*0.30))/vec2(1.0,0.68);float ve=length(e),rv=16.0+34.0*ra(t/0.30),tv=texture(nhieu,vec2(atan(e.y,e.x)*0.6366,0.2)).r,v=exp(-pow((ve-rv)/(5.0+6.0*tv),2.0))*(0.35+0.9*tv)*smoothstep(0.05,0.12,t)*(1.0-smoothstep(0.18,0.36,t))*vong_dau;o=cong(o,vec4(mau_vong,0.7)*min(v,1.0)*0.85);
	// cột bụi vàng: thân hẹp, đầu xòe, hạt dâng lên
	float len_=ra(t/0.42),y=(R*0.52-p.y)/(R*1.36*max(len_,0.05)),rg=R*(0.24+0.40*smoothstep(0.52,0.92,y)),co=exp(-pow(p.x/rg,2.0)*1.5)*smoothstep(-0.04,0.10,y)*(1.0-smoothstep(0.80,1.06,y));
	float h1=texture(nhieu,p*vec2(0.085,0.050)+vec2(0.0,t*0.9)).r,h2=texture(nhieu,p*vec2(0.026,0.018)+vec2(0.0,t*0.5)).r,h=smoothstep(0.28,0.88,h1*0.5+h2*0.5)*co*hien*tat;o=cong(o,vec4(mix(mau_bui,sang,0.35*h),0.75)*min(h*1.25*bui_vang,1.0));
	float f=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+4.0);float u=fract(z.y+t*0.8),yy=R*0.50-u*R*1.36*len_;f+=dom(p-vec2((z.x-0.5)*2.0*R*(0.22+0.42*smoothstep(0.5,0.9,u)),yy),0.5+0.7*z2.x)*sin(u*3.1416);}
	f=min(f*bui_vang,1.0)*hien*tat;o=cong(o,vec4(mix(mau_bui,vec3(1.0,0.95,0.6),0.5)*f,f*0.8));
	// sợi khí đỏ cam lượn quanh
	float s=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong+5.0);vec2 w=xoay(z.x*2.6-1.3+i)*p/(R*vec2(0.94,0.30+0.28*z.y));float g=atan(w.y,w.x),u=mod(g-PI2*(t*1.1+z.y),PI2)/PI2;s+=exp(-pow((length(w)-1.0)*R*0.42/0.62,2.0))*smoothstep(0.45,1.0,u);}
	s=min(s*soi_khi*0.8,1.0)*smoothstep(0.0,0.10,t)*(1.0-smoothstep(0.72,0.95,t));o=cong(o,vec4(mix(giua,sang,0.25)*s,s*0.75)*0.85);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
