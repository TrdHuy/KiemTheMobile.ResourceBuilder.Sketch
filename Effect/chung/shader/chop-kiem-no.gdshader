shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chớp nổ: vệt kiếm nhọn lần lượt cắm vào từ ba phía, lõi trắng, quầng cam nhiều lớp với tia chữ thập, mảnh lửa vỡ nở ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 62.0; // Quầng rộng
uniform float vet_kiem : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt kiếm
uniform float dai_vet : hint_range(20.0, 130.0, 1) = 92.0; // Vệt dài
uniform float quang_cam : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng cam
uniform float manh_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh lửa vỡ
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.72, 0.30, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.60, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.80); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float vet(vec2 p,float g,float s0){   // chùm vệt nhọn hướng g, cắm vào tâm lúc s0
	float s=(t-s0)/0.26;if(s<=0.0||s>=1.0)return 0.0;vec2 u=vec2(cos(g),sin(g)),v=vec2(-u.y,u.x);float o=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.1+g*7.0);float x=dot(p,u),y=dot(p,v)-(i-2.5)*0.055*x-(z.x-0.5)*3.0,L=dai_vet*(0.60+0.40*z.y)*ra(s*2.4),b=L*smoothstep(0.35,1.0,s)*0.8,h=clamp((x-b)/max(L-b,1.0),0.0,1.0);o=max(o,(1.0-smoothstep(0.0,2.4*sin(h*3.1416)*(1.0-h*0.5)+0.25,abs(y)))*step(b,x)*step(x,L));}
	return o*(1.0-smoothstep(0.72,1.0,s));}
void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),hien=smoothstep(0.10,0.24,t),tat=1.0-smoothstep(0.72,0.99,t),mo=ra((t-0.10)/0.36);vec4 o=vec4(0.0);
	// quầng: vài lớp tròn mềm lồng nhau, méo nhẹ theo tia
	float R=ban_kinh*(0.45+0.60*mo),mx=r*(1.0-0.10*abs(cos(a*2.0))),q=0.0;for(float i=0.0;i<4.0;i+=1.0){float Ri=R*(1.0-0.20*i);q+=(1.0-smoothstep(Ri*0.90,Ri,mx))*(0.09+0.045*i);}
	q*=hien*(1.0-smoothstep(0.56,0.92,t))*(0.78+0.22*sin(t*30.0))*quang_cam;o=vec4(mix(toi,giua,clamp(q*1.8,0.0,1.0)),0.70)*min(q,1.0);
	// tia chữ thập và tia chéo
	float x=exp(-abs(p.x)*0.75)*exp(-pow(p.y/(R*0.72),2.0))+exp(-abs(p.y)*0.75)*exp(-pow(p.x/(R*0.72),2.0)),l=clamp(1.0-r/(R*1.15),0.0,1.0);vec2 c=xoay(0.72)*p;x+=0.55*(exp(-abs(c.x)*1.1)*exp(-pow(c.y/(R*0.45),2.0))+exp(-abs(c.y)*1.1)*exp(-pow(c.x/(R*0.45),2.0)));o=cong(o,vec4(giua,0.6)*min(x*0.62,1.0)*l*hien*(1.0-smoothstep(0.66,0.94,t))*quang_cam);
	// mảnh lửa vỡ: khối dẹt ngang, sần, nở dần
	float n1=may(p/(5.0+3.0*mo)),n2=min_hat(p/(1.2+0.5*mo)+40.0),Rm=ban_kinh*(0.30+0.46*ra((t-0.12)/0.75)),d=length(p/vec2(1.28,0.84))/Rm,m=(1.0-smoothstep(0.55,1.05,d+(0.5-n1)*0.5))*smoothstep(0.42+0.20*t,0.62+0.16*t,n1*0.45+n2*0.55+0.24*(1.0-d))*hien*tat*manh_lua;o=tren(vec4(mix(mix(toi,vec3(0.75,0.16,0.02),smoothstep(0.6,1.0,d)),mix(giua,sang,0.42*smoothstep(0.6,0.1,d)),smoothstep(0.42,0.72,n2+0.20*(1.0-d))),0.90)*m*0.92,o);
	// lõi
	float k=exp(-r*r/(26.0+60.0*(1.0-smoothstep(0.3,0.8,t))))*1.35+exp(-r*r/420.0)*0.42;k*=smoothstep(0.06,0.18,t)*tat*loi;o=cong(o,vec4(mix(giua,sang,smoothstep(0.3,0.9,k)),0.90)*min(k,1.0));
	float v=max(vet(p,-0.98,0.0),max(vet(p,0.62,0.19),vet(p,2.92,0.31)))*vet_kiem;o=tren(vec4(mix(giua,sang,0.12+0.80*(1.0-smoothstep(0.0,ban_kinh*0.9,r))),0.92)*v,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
