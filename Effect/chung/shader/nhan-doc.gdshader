shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nhân độc: lõi sáng trong mây đen lấm tấm, khí tím cuộn quanh, co lại rồi bung thành kim mảnh và sao trắng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 66.0; // Bán kính mây
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float may_den : hint_range(0.0, 1.5, 0.01) = 0.9; // Mây đen
uniform float khi_cuon : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí cuộn
uniform float so_kim : hint_range(0.0, 40.0, 1) = 28.0; // Số kim
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.0, 0.26, 0.09); // Màu đậm
uniform vec3 giua : source_color = vec3(0.04, 0.88, 0.36); // Màu lõi
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.92); // Màu sáng
uniform vec3 mau_khi : source_color = vec3(0.17, 0.10, 0.24); // Màu khí cuộn
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),hien=smoothstep(0.04,0.18,t),co=1.0-0.62*smoothstep(0.34,0.60,t),no=smoothstep(0.46,0.72,t),tat=1.0-smoothstep(0.76,1.0,t);vec4 o=vec4(0.0);
	float n1=texture(nhieu,p*0.016/co+vec2(t*0.2,0.0)).r,n2=texture(nhieu,p*0.030/co).r,n3=texture(nhieu,p*0.10).r,nx=n1*0.5+n2*0.5;
	// khí tím cuộn: các cung mảnh lệch tâm
	float k=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float g=z.x*PI2,R=ban_kinh*(0.52+0.34*z.y)*(0.72+0.28*co);vec2 q=p-vec2(cos(g),sin(g))*ban_kinh*0.42*co;float u=mod(atan(q.y,q.x)-g+t*2.6,PI2)/PI2,d=(length(q)-R)/(0.9+1.6*u);k+=exp(-d*d)*smoothstep(0.0,0.25,u)*(1.0-smoothstep(0.45,0.80,u));}
	k=min(k*khi_cuon,1.0)*hien*(1.0-smoothstep(0.66,0.96,t));o=vec4(mau_khi,1.0)*k*0.62;
	// mây đen lấm tấm
	float m=r/(ban_kinh*0.92*co),d1=(1.0-smoothstep(0.30,1.0,m+(0.5-nx)*0.7)),lam=smoothstep(0.52,0.66,n3)*(1.0-smoothstep(0.55,1.15,m));o=tren(vec4(toi*0.12,1.0)*min(d1*0.80+lam*0.55,1.0)*may_den*hien*(1.0-no),o);
	// lõi: viền sần, lòng loang
	float Rl=ban_kinh*0.42*co,e=1.0-smoothstep(Rl*0.62,Rl*1.10,r+(0.5-n2)*Rl*0.9),v=smoothstep(0.30,0.70,nx+0.22*smoothstep(0.2,0.9,r/Rl));o=tren(vec4(mix(toi*1.5,mix(giua,sang,0.18*v),v),0.92)*e*loi*hien*(1.0-no*0.85),o);o=cong(o,vec4(giua,0.35)*exp(-r*r/(Rl*Rl*2.2))*0.42*loi*hien*(1.0-no));
	// kim bung ra
	float s=ra((t-0.42)/0.42);if(t>0.42){float f=0.0,x=0.0;for(float i=0.0;i<so_kim;i+=1.0){vec2 z=bam(i*2.7+hat_giong+9.0);float g=(i+z.x*0.9)/so_kim*PI2;vec2 u=vec2(cos(g),sin(g));float L=ban_kinh*(0.55+0.95*z.y)*s,h=dot(p,u)/max(L,1.0),n=abs(dot(p,vec2(-u.y,u.x))),q=(1.0-smoothstep(0.2,2.1*(1.0-h)+0.6,n))*step(0.0,h)*(1.0-smoothstep(0.88,1.0,h));f=max(f,q);x=max(x,q*step(0.5,z.y));}
		f*=1.0-smoothstep(0.66,0.98,t);o=tren(vec4(mix(toi*0.9,giua*0.80,x),0.92)*f*0.92,o);}
	float w=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong),z2=bam(i*5.3+1.0);float g=z.x*PI2;vec2 q=p-vec2(cos(g),sin(g))*ban_kinh*z.y*0.72*(0.4+0.6*s);float b=smoothstep(0.50+0.16*z2.x,0.60+0.16*z2.x,t)*(1.0-smoothstep(0.80+0.1*z2.y,0.97,t));w+=(dom(q,1.0+z2.y)+0.55*exp(-abs(q.x)*1.4-abs(q.y)*0.22)+0.55*exp(-abs(q.y)*1.4-abs(q.x)*0.22))*b;}
	w+=exp(-r*r/60.0)*no*tat*0.8;w=min(w*sao,1.0);o=cong(o,vec4(sang*w,w*0.85));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
