shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hố gai trên đất: lòng đan dây sẫm, gai mảnh tua ra bốn phía, lá khô vướng quanh, hơi khí nhẹ bên trong. Lặp hay đứng yên đều được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 48.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.56; // Độ dẹt
uniform float so_gai : hint_range(10.0, 60.0, 1) = 44.0; // Số gai
uniform float long_ho : hint_range(0.0, 1.5, 0.01) = 1.0; // Lòng hố
uniform float la_kho : hint_range(0.0, 1.5, 0.01) = 1.0; // Lá khô
uniform float hoi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Hơi khí

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.07, 0.07, 0.05); // Màu gai
uniform vec3 giua : source_color = vec3(0.20, 0.52, 0.20); // Màu hơi khí
uniform vec3 sang : source_color = vec3(0.48, 0.47, 0.38); // Màu gai sáng
uniform vec3 mau_la : source_color = vec3(0.78, 0.54, 0.06); // Màu lá
group_uniforms;

void fragment(){
	vec2 p=diem(UV)/vec2(1.0,nghieng);float r=length(p)/ban_kinh,n1=texture(nhieu,p*0.030).r,n2=texture(nhieu,p*0.080).r;vec4 o=vec4(0.0);
	// bóng đất và lòng hố
	o=vec4(toi*0.5,1.0)*(1.0-smoothstep(0.20,0.92,r+(0.5-n1)*0.5))*0.50*long_ho;
	// gai gãy khúc tua ra
	float g=0.0,s=0.0;for(float i=0.0;i<so_gai;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+3.0);float b=(i+z.x*0.8)/so_gai*PI2;vec2 u=vec2(cos(b),sin(b)),v=vec2(-u.y,u.x);float d0=ban_kinh*(0.34+0.16*z2.x),L=ban_kinh*(0.34+0.42*z.y*z.y+0.12*z2.y),x=(dot(p,u)-d0)/L,y=dot(p,v)-gap(x*3.0+i,i)*4.5*x;
		float w=(1.0-smoothstep(0.0,0.9,abs(y)-1.7*(1.0-x)-0.15))*step(0.0,x)*(1.0-smoothstep(0.92,1.0,x));g=max(g,w);s=max(s,w*step(0.62,z2.y)*(1.0-x));}
	o=tren(vec4(mix(toi,sang,s*0.75),0.96)*g*0.92,o);
	// lòng đan: hai lớp dây chéo
	float lo=1.0-smoothstep(0.34,0.58,r+(0.5-n1)*0.2),c1=abs(fract((p.x+p.y*0.35+5.0*n1)/8.5)-0.5),c2=abs(fract((p.y*1.1-p.x*0.25+5.0*n2)/7.5)-0.5),day=max(smoothstep(0.24,0.36,c1),smoothstep(0.26,0.38,c2));o=tren(vec4(mix(toi*0.6,sang*0.95,day*(0.45+0.6*n2)),0.90)*lo*long_ho*0.92,o);
	// hơi khí thoảng, đi theo vòng nên nối liền
	float k=(1.0-smoothstep(0.10,0.75,abs(r-0.42)*1.6))*smoothstep(0.38,0.72,texture(nhieu,p*0.022+vong(0.05)).r)*hoi_khi;o=cong(o,vec4(giua,0.45)*k*0.36);
	// lá khô cong
	for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong+2.0),z2=bam(i*6.1+5.0);float b=(i+0.7*z.x)/7.0*PI2;vec2 q=xoay(-(b+1.2*z2.x-0.6))*(diem(UV)-vec2(cos(b),sin(b)*nghieng)*ban_kinh*(0.55+0.36*z.y));float L=2.6+3.6*z2.y;q.y+=q.x*q.x*0.05;float d=abs(q.y)-2.0*(1.0-q.x*q.x/(L*L)),a=(1.0-smoothstep(-0.3,0.7,d))*step(abs(q.x),L);o=tren(vec4(mix(mau_la*0.55,mau_la,smoothstep(1.2,-1.2,q.y)),0.96)*a*la_kho,o);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
