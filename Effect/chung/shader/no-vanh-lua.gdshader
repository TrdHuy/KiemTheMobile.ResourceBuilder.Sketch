shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nổ thành vành lửa: chớp tia trắng, vòng vàng rực mép tia bạc, rồi vành cam cháy lan ra, vệt bụi vàng cắt chéo, tâm rỗng lấm tấm.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 70.0; // Bán kính cuối
uniform float vong_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng vàng
uniform float tia_bac : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia bạc
uniform float vanh_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành lửa
uniform float vet_cheo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt bụi chéo
uniform float hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.86, 0.26, 0.02); // Màu vành
uniform vec3 giua : source_color = vec3(1.0, 0.56, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.93, 0.16); // Màu vòng
uniform vec3 mau_tia : source_color = vec3(1.0, 0.93, 0.86); // Màu tia
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float bu=ra(t/0.62),Rn=ban_kinh*(0.48+0.52*bu),Rt=ban_kinh*mix(0.10,0.58,ra(t/0.75)),r=length(p),a=atan(p.y,p.x),tat=1.0-smoothstep(0.62,0.98,t);vec4 o=vec4(0.0);
	float n1=texture(nhieu,p*0.013).r,n2=texture(nhieu,p*0.034+0.2).r,nx=n1*0.55+n2*0.45,sg=clamp(texture(nhieu,vec2(a*1.11408,0.37)).r*texture(nhieu,vec2(a*1.75070,0.71)).r*2.1,0.0,1.0);
	// vành lửa: mép ngoài mềm, đốm đỏ rực cháy trên vành
	float e=smoothstep(Rt*0.80,Rt*1.12,r)*(1.0-smoothstep(Rn*0.86,Rn*1.04+(nx-0.5)*12.0*t,r)),chay=smoothstep(0.50,0.72,nx)*smoothstep(0.18,0.45,t);
	o=vec4(mix(mix(toi,giua,0.55),mix(toi,giua,0.15)*1.1,chay),0.78)*e*mix(0.42,0.95,chay)*mix(0.62,1.0,smoothstep(0.1,0.4,t))*vanh_lua*tat;
	float bo=exp(-pow((r-Rn)/1.8,2.0))*(1.0-smoothstep(0.35,0.70,t))*0.45*vanh_lua;o=cong(o,vec4(giua,0.6)*bo);
	// vòng vàng và nan tia bạc bên trong
	float Rv=ban_kinh*mix(0.20,0.60,ra(t/0.45)),vv=smoothstep(0.10,0.20,t)*(1.0-smoothstep(0.36,0.60,t)),d=(r-Rv)/3.0,g=exp(-d*d)*vv*vong_vang;
	float ti=smoothstep(0.34,0.75,sg)*smoothstep(Rv*0.45,Rv*0.62,r)*(1.0-smoothstep(Rv*0.92,Rv*1.02,r))*vv*tia_bac;o=cong(o,vec4(mau_tia*0.92,0.8)*ti*0.85);
	float dai_=smoothstep(0.62,0.80,sg)*0.8*smoothstep(Rv*0.6,Rv*0.9,r)*(1.0-smoothstep(Rv*1.1,Rv*1.45,r))*vv*tia_bac;o=cong(o,vec4(mau_tia,0.8)*dai_*0.8);o=cong(o,vec4(mix(sang,vec3(1.0),0.25*g),0.95)*min(g*1.25,1.0));
	// vệt bụi chéo mảnh hai đầu
	vec2 c=xoay(0.60)*p;float vb=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong);float k=c.y-(z.x-0.5)*13.0+c.x*(z.y-0.5)*0.07;vb+=exp(-k*k*0.42)*(0.5+0.5*z.y);}
	vb*=(1.0-smoothstep(0.5,1.28,abs(c.x)/Rn))*smoothstep(0.26,0.46,t)*tat*(0.45+0.8*n2);vb=min(vb*vet_cheo*0.75,1.0);o=cong(o,vec4(mix(giua,sang,0.45)*vb,vb*0.6)*0.85);
	// hạt vàng trong lòng
	float f=0.0;for(float i=0.0;i<64.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.9+6.0);float gg=z.x*PI2,b=sqrt(z.y)*ban_kinh*(0.18+0.50*ra(t/0.6));f+=dom(p-vec2(cos(gg),sin(gg))*b,0.45+0.55*z2.x);}
	f=min(f*hat,1.0)*tat*smoothstep(0.0,0.1,t);o=cong(o,vec4(mix(giua,sang,0.7)*f,f*0.7));
	// chớp tia đầu
	float no=(1.0-smoothstep(0.06,0.20,t))*smoothstep(0.0,0.04,t),l=exp(-r/(3.0+16.0*pow(sg,2.2)))*(1.0-smoothstep(20.0,46.0,r));o=cong(o,vec4(vec3(1.0,0.99,0.95),0.95)*min(l*1.8,1.0)*no);
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
