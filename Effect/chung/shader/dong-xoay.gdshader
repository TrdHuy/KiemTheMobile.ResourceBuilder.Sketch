shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Xoáy nước nằm trên đất: dòng chảy cuộn vào tâm, bọt trắng, cánh nước quét ngoài và giọt bắn lên. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 60.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.7; // Độ nghiêng
uniform float do_xoan : hint_range(0.0, 3.0, 0.01) = 1.0; // Độ xoắn vào tâm
uniform float dong_nuoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Dòng nước
uniform float bot : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt trắng
uniform float mat_nuoc : hint_range(0.0, 1.5, 0.01) = 0.5; // Mặt nước
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 0.5; // Tâm sáng
uniform float canh_nuoc : hint_range(0.0, 8.0, 1) = 0.0; // Số cánh nước quét
uniform float giot : hint_range(0.0, 2.0, 0.01) = 0.0; // Giọt bắn lên
uniform float cao_giot : hint_range(20.0, 160.0, 1) = 80.0; // Tầm giọt bắn
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.20, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.56, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 0.94, 1.0); // Màu sáng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.15,0.68),vao_ra),R=ban_kinh*mix(1.0,0.45+0.55*ra(t/0.6),vao_ra),r=length(d),g=atan(d.y,d.x)/PI2,x=r/R;vec4 o=vec4(0.0);
	float xo=log(max(x,0.02))*do_xoan*0.5,meo=(texture(nhieu,d*0.006).r-0.5)*0.10;
	float n1=texture(nhieu,vec2(g+xo+t,x*0.95+meo)).r,n2=texture(nhieu,vec2(g*2.0+xo*2.0+t+0.37,x*1.7+meo+0.2)).r,mep=1.0-smoothstep(0.78,1.04,x+(n1-0.5)*0.30);
	o=mem((0.30+0.55*n1)*mat_nuoc*mep*smoothstep(-0.1,0.35,x),toi,mix(toi,giua,0.75),giua,0.62);
	float v=smoothstep(0.50,0.66,n1*0.45+n2*0.62)*mep*smoothstep(0.06,0.22,x);o=tren(mem(v*dong_nuoc*0.95,toi,giua,sang,0.82),o);
	// vòng cuộn rõ nét, so le nhau
	for(float i=0.0;i<5.0;i+=1.0){float s=fract(g+xo+t+i*0.38),Ri=0.24+0.17*i,b=(x-Ri-0.06*(s-0.5))/(0.012+0.020*s),e=exp(-b*b)*smoothstep(0.05,0.8,s)*(1.0-smoothstep(0.88,1.0,s));o=tren(mem(e*dong_nuoc*1.15,toi,mix(giua,sang,0.35),mix(sang,vec3(1.0),0.4),0.85),o);}
	float bt=smoothstep(0.62,0.76,texture(nhieu,vec2(g*3.0+xo*3.0+t*2.0,x*3.1)).r)*smoothstep(0.42,0.62,n2)*mep*smoothstep(0.25,0.5,x)*(0.45+0.55*smoothstep(-0.5,0.8,dot(d/R,vec2(0.45,0.80))))*bot;bt=min(bt,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*bt,bt*0.9),o);
	float l=exp(-x*x*14.0)*loi_sang*(0.85+0.1*sin(t*PI2));o=tren(mem(min(l,1.2)*1.1,toi,giua,sang,0.85),o);
	if(canh_nuoc>0.0){float k=ra(t/0.55),mo=1.0-muot(0.30,0.72,t);vec2 q=p+vec2(0.0,ban_kinh*0.55*(1.0-k));float rq=length(q/vec2(1.0,mix(1.0,nghieng,k))),gq=atan(q.y,q.x)/PI2,Rq=ban_kinh*(0.35+0.95*k),h=clamp(rq/Rq,0.0,1.0),c=abs(fract(gq*canh_nuoc+h*(0.6+0.5*k)-t*1.6+0.5)-0.5)/canh_nuoc*PI2*rq,w=(1.0+ban_kinh*0.085)*pow(max(1.0-h,0.0),0.7)*smoothstep(0.0,0.25,h)+0.3;
		float e=exp(-c*c/(w*w))*(1.0-smoothstep(0.86,1.0,h));o=tren(mem(e*1.1*mix(1.0,mo,vao_ra),toi,giua,sang,0.88)*muot(0.0,0.08,t),o);}
	if(giot>0.0){vec2 e;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+5.0),z2=bam(i*6.1+2.0);float k=mix(fract(z2.x+t),clamp((t-0.18-0.25*z2.x)/0.62,0.0,1.0),vao_ra),co_=1.8+2.8*z2.y;e=p-vec2((z.x-0.5)*ban_kinh*(0.5+1.0*k),-cao_giot*(0.35+0.75*z.y)*sin(min(k*0.72,1.0)*3.1416));
			float rr=length(e),a=sin(k*3.1416)*min(giot,1.0);o=tren(vec4(mix(giua,sang,0.4),0.75)*(1.0-smoothstep(co_-0.7,co_+0.5,rr))*a*0.7,o);o=tren(vec4(mix(sang,vec3(1.0),0.6),0.95)*exp(-dot(e+vec2(-0.3,0.35)*co_,e+vec2(-0.3,0.35)*co_)/(co_*co_*0.16))*a,o);}}
	COLOR=cuoi(net_chung(o*env,1.0,1.0,0.0))*COLOR.a;
}
