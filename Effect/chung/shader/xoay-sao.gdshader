shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Xoáy sao: mây khí tơ mảnh tỏa tròn, ba nhánh chuỗi hạt sáng cuộn dần vào tâm.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 125.0, 1) = 86.0; // Bán kính
uniform float so_nhanh : hint_range(1.0, 5.0, 1) = 3.0; // Số nhánh hạt
uniform float do_cuon : hint_range(0.0, 5.0, 0.05) = 2.3; // Độ cuộn nhánh
uniform float hat_nhanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt trên nhánh
uniform float may_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây tơ
uniform float bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.17, 0.66); // Màu tâm
uniform vec3 giua : source_color = vec3(0.13, 0.50, 0.86); // Màu mây
uniform vec3 sang : source_color = vec3(0.50, 0.90, 1.0); // Màu hạt
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float r=length(p)/ban_kinh,a=atan(p.y,p.x),hien=smoothstep(0.0,0.16,t),tat=1.0-smoothstep(0.74,1.0,t);vec4 o=vec4(0.0);
	float x=a+r*0.5-t*0.6,so=texture(nhieu,vec2(x*1.11408,r*0.22)).r*0.55+texture(nhieu,vec2(x*1.75070,r*0.30+0.4)).r*0.45,n1=texture(nhieu,p*0.013+t*0.12).r;
	float m=(1.0-smoothstep(0.15,1.0,r+(0.5-so)*0.40+(0.5-n1)*0.60)),k=m*(0.30+0.95*smoothstep(0.18,0.85,so*0.6+n1*0.4))*hien*tat*may_to;o=vec4(mix(giua,toi,clamp(1.0-r*1.5+t*0.8-0.3,0.0,1.0)),0.70)*min(k*0.72,1.0);
	o=cong(o,vec4(toi*1.2,0.55)*exp(-r*r*7.0)*0.55*smoothstep(0.2,0.5,t)*tat*may_to);
	// nhánh hạt: hiện từ ngoài vào, co dần và xoay
	float h=0.0,q=0.0,thu=1.0-0.50*smoothstep(0.40,0.86,t);
	for(float j=0.0;j<so_nhanh;j+=1.0){for(float i=0.0;i<18.0;i+=1.0){float u=i/17.0,b=smoothstep((1.0-u)*0.26,(1.0-u)*0.26+0.10,t)*(1.0-smoothstep(0.70,0.92,t+(1.0-u)*0.10));if(b<=0.0)continue;vec2 z=bam(i*2.3+j*17.0+hat_giong);float g=j*PI2/so_nhanh+0.6-u*do_cuon+t*1.8,R=ban_kinh*(0.16+0.80*u)*thu;vec2 c=p-vec2(cos(g),sin(g))*R-(z-0.5)*3.0;float d=dot(c,c);h+=exp(-d/(2.2+3.6*z.x))*b;q+=exp(-d/46.0)*b;}}
	o=cong(o,vec4(mix(giua,sang,0.45),0.45)*min(q*0.34*hat_nhanh,1.0));h=min(h*hat_nhanh,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.35*h),0.9)*h);
	float f=0.0;for(float i=0.0;i<36.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*5.1+8.0);float g=z.x*PI2+t*0.8;f+=dom(p-vec2(cos(g),sin(g))*ban_kinh*(0.25+0.85*z.y)*mix(1.0,thu,0.5),0.45+0.5*z2.x);}
	f=min(f*bui,1.0)*hien*tat;o=cong(o,vec4(sang*f,f*0.7)*0.8);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
