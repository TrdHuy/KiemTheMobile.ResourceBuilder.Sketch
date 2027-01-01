shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gậy quét vòng tung vành bụi trắng vàng lớn trên đất, vệt gió cong quanh vành, tia lửa vàng dài bắn thẳng ra, đá nâu văng lên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(60.0, 170.0, 1) = 108.0; // Vành bụi rộng
uniform float tam_tia : hint_range(80.0, 230.0, 1) = 182.0; // Tia bắn xa
uniform float bui_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi trắng
uniform float vet_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt gió
uniform float tia_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia lửa
uniform float da_nau : hint_range(0.0, 2.0, 0.01) = 1.0; // Đá nâu

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.46, 0.40, 0.18); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.82, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.80); // Màu sáng
uniform vec3 mau_da : source_color = vec3(0.42, 0.20, 0.03); // Màu đá
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,14.0),d=c/vec2(1.0,0.76);float r=length(d),g=atan(d.y,d.x),k=ra(t/0.6),R=ban_kinh*mix(0.80,1.10,k),hien=smoothstep(-0.05,0.05,t),tat=1.0-smoothstep(0.55,0.80,t),n=may(p/17.0+vec2(t,2.0)),n2=may(p/7.0+4.0);vec4 o=vec4(0.0);
	float hb=smoothstep(0.06,0.24,t)*(1.0-0.62*smoothstep(0.36,0.52,t))*tat,e=exp(-pow((r-R)/(ban_kinh*0.38),2.0));o=vec4(mix(vec3(0.66,0.64,0.46),vec3(0.98,0.97,0.78),smoothstep(0.35,0.70,n2)),0.80)*e*smoothstep(0.30,0.72,n*0.7+n2*0.34)*0.94*hb*bui_trang;
	// cụm bụi nhỏ rải quanh lúc đầu
	float b=0.0;for(float i=0.0;i<70.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+5.0);float gg=i*2.39996,Rb=R*(0.62+0.45*z.x);b+=(1.0-smoothstep(0.3,1.1,length(c-vec2(cos(gg),sin(gg)*0.76)*Rb+vec2(0.0,8.0*z.y))/(1.6+3.8*z2.x)))*(0.4+0.6*z2.y);}o=cong(o,vec4(0.92,0.92,0.78,0.80)*min(b,1.0)*0.80*hien*(1.0-smoothstep(0.30,0.55,t))*bui_trang);
	// vệt gió cong
	float f=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+2.0);float q=mod(g-t*2.4-z.x*6.28,PI2)/PI2,l=r-R*(0.62+0.66*z.y);f+=exp(-pow(l/(0.5+2.6*smoothstep(0.70,0.9,q)*z.x),2.0))*smoothstep(0.80,0.94,q)*(1.0-smoothstep(0.95,1.0,q));}o=cong(o,vec4(mix(giua,vec3(1.0,1.0,0.90),0.7),0.90)*min(f,1.0)*hien*tat*vet_gio);
	// tia lửa bắn thẳng
	float s=0.0,sq=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+6.0),z2=bam(i*5.1+1.0);float gg=(i+z.x*0.9)/34.0*PI2,s0=tam_tia*mix(0.30+0.25*z.y,0.42+0.55*z.y,k),L=(12.0+34.0*z2.x)*mix(0.7,1.2,k);vec2 u=normalize(vec2(cos(gg),sin(gg)*0.80));float x=(dot(c,u)-s0)/L,y=abs(dot(c,vec2(-u.y,u.x)));s+=(1.0-smoothstep(0.4,1.2,y/(1.5*x+0.25)))*step(0.0,x)*step(x,1.0)*step(0.12,z2.y);sq+=exp(-y*y/18.0)*smoothstep(-0.1,0.3,x)*(1.0-smoothstep(0.8,1.1,x))*step(0.12,z2.y);}o=cong(o,vec4(giua,0.6)*min(sq,1.0)*0.34*hien*tat*tia_vang);o=cong(o,vec4(mix(giua,sang,0.35),0.95)*min(s,1.0)*hien*tat*tia_vang);
	float a=0.0,a2=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+8.0),z2=bam(i*4.7+3.0);float gg=i*2.39996,s1=0.35+0.75*ra(t/0.8);vec2 q=xoay(z2.x*6.0+t*6.0)*(c-vec2(cos(gg),sin(gg)*0.76)*ban_kinh*(0.5+0.8*z.x)*s1+vec2(0.0,110.0*z.y*sin(min(t*1.6,1.0)*3.1416*0.62)));float co=1.8+2.6*z2.y,l=max(abs(q.x)*0.9+abs(q.y)*0.5,abs(q.y))-co;a=max(a,1.0-smoothstep(-0.6,0.6,l));a2=max(a2,1.0-smoothstep(0.0,co,length(q-vec2(co*0.3,-co*0.4))));}o=tren(vec4(mix(mau_da,vec3(0.90,0.56,0.14),a2),0.95)*a*hien*tat*da_nau,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
