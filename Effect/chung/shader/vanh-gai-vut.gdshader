shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành gai lửa quanh người cuốn thành một đuôi vút lên, gợn sáng trên đất, lõi trắng và hạt sáng giữa vành.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 42.0; // Bán kính vành
uniform float gai : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai lửa
uniform float duoi_vut : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi vút lên
uniform float gon_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Gợn đất
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi trắng
uniform float hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.14, 0.68, 0.08); // Màu gợn đất
uniform vec3 giua : source_color = vec3(0.86, 0.82, 0.10); // Màu gai
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.66); // Màu sáng
uniform vec3 mau_hat : source_color = vec3(0.10, 0.92, 0.36); // Màu hạt
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.05,0.17,t),tat=1.0-smoothstep(0.66,0.98,t),lan=ra(t/0.34);vec4 o=vec4(0.0);
	// gợn đất: nhiều vòng dẹt rộng dần, có khe tối
	vec2 e=(p-vec2(0.0,42.0))/vec2(1.0,0.54);float r=length(e)/(ban_kinh*2.05*(0.55+0.45*lan)),vg=(0.5+0.5*cos(r*26.0-t*3.0))*(1.0-smoothstep(0.55,1.02,r)),na=0.75+0.25*cos(atan(e.y,e.x)*20.0);o=vec4(mix(mix(giua,toi,smoothstep(0.10,0.45,r)),sang,0.12*vg),0.78)*(vg*0.95*na+0.34*(1.0-smoothstep(0.4,1.05,r)))*hien*tat*gon_dat*0.92;
	// vành gai
	vec2 q=p-vec2(0.0,10.0);float a=atan(q.y,q.x),d=length(q/vec2(1.0,1.04)),R=ban_kinh*(0.76+0.24*lan),s1=texture(nhieu,vec2(a*1.11408+t*0.4,0.3)).r*texture(nhieu,vec2(a*1.75070,0.8)).r*2.2,x=(d-R)/(ban_kinh*(0.09+0.24*s1)),y=(d-R)/(ban_kinh*0.17);
	float k=(x>0.0?exp(-x*x*1.4):exp(-y*y*1.3))*(0.45+0.80*s1);
	// đuôi: phần vành trên trái cuốn ra, vút lên phải
	float u=clamp((q.x+ban_kinh*0.95)/(ban_kinh*2.25),0.0,1.0),yc=-ban_kinh*(0.22+1.55*pow(u,0.62))+ban_kinh*0.12*sin(u*6.0),b=(q.y-yc)/(ban_kinh*(0.40*(1.0-u)+0.20)),s2=texture(nhieu,vec2(q.x*0.055+q.y*0.016,0.35+t*0.3)).r,v=exp(-b*b*1.5)*smoothstep(0.0,0.07,u)*(1.0-smoothstep(0.82,1.0,u))*smoothstep(0.02,0.34,lan*1.5-u*0.9)*(0.55+1.1*s2)*duoi_vut*smoothstep(0.12,0.26,t);
	k=max(k*gai,v)*hien*(1.0-smoothstep(0.58,0.92,t));o=tren(vec4(mix(giua*0.82,sang,smoothstep(0.58,1.10,k)),0.86)*min(k,1.0)*0.92,o);
	// lõi trắng và hạt
	vec2 c=p-vec2(-2.0,-14.0);float l=exp(-dot(c,c)/90.0)*1.3+exp(-dot(c,c)/420.0)*0.35;l*=hien*(1.0-smoothstep(0.42,0.70,t))*loi;o=cong(o,vec4(mix(mau_hat,vec3(1.0),smoothstep(0.25,0.8,l)),0.9)*min(l,1.0));
	float f=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+3.0);vec2 h=p-vec2((z.x-0.5)*ban_kinh*(1.6+0.9*t),ban_kinh*(0.55-1.75*z.y)-t*22.0*z2.x);f+=(dom(h,1.1+1.1*z2.y)+0.30*exp(-abs(h.x)*1.8-abs(h.y)*0.5)+0.30*exp(-abs(h.y)*1.8-abs(h.x)*0.5))*step(0.25,fract(z2.x*9.0+t*2.0));}
	f=min(f*hat,1.0)*hien*tat;o=cong(o,vec4(mix(mau_hat,vec3(1.0),0.35*f),0.8)*f);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
