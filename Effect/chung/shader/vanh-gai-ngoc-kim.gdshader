shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành gai ngọc tua tủa quanh vòng tròn, vụn trắng xếp vảy lượn bên trong, giữa chừng kim sáng bung từ tâm rồi rút lại.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 58.0; // Vòng rộng
uniform float so_gai : hint_range(20.0, 90.0, 1) = 84.0; // Số gai
uniform float vanh_gai : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành gai
uniform float vun_vay : hint_range(0.0, 2.0, 0.01) = 1.0; // Vụn vảy
uniform float kim_tam : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim từ tâm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.40, 0.32); // Màu đậm
uniform vec3 giua : source_color = vec3(0.22, 0.80, 0.62); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 1.0, 0.98); // Màu sáng
uniform vec3 mau_kim : source_color = vec3(1.0, 0.84, 0.62); // Màu kim
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(0.86,1.0);float r=length(d),a=atan(d.y,d.x),R=ban_kinh;vec4 o=vec4(0.0);o=vec4(toi,0.55)*exp(-pow((r-R*1.06)/(R*0.24),2.0))*0.20*vanh_gai;
	// gai: mỗi gai một đoạn thuôn, chụm lệch quanh vòng
	float f=0.0,g0=0.0,h=0.0;float N=so_gai,id0=floor((a/PI2+0.5)*N);for(float j=-5.0;j<6.0;j+=1.0){float id=mod(id0+j+N,N);vec2 z=bam(id*2.3+hat_giong),z2=bam(id*4.1+9.0);float g=((id+0.5)/N-0.5)*PI2+(z.x-0.5)*0.10,rung=0.10*sin(t*PI2+z2.x*6.3),L=R*(0.22+0.50*z.y*z.y+0.08*sin(t*PI2+z2.y*6.3));vec2 c=vec2(cos(g),sin(g))*R*(0.94+0.36*(z2.x-0.5)),u=vec2(cos(g+(z2.y-0.5)*2.6+rung),sin(g+(z2.y-0.5)*2.6+rung)),q=d-c;float x=dot(q,u)/L,w=abs(dot(q,vec2(-u.y,u.x))),m=(1.0-smoothstep(0.1,1.0,w/(1.25*(1.0-abs(x*1.4-0.4))+0.25)))*step(-0.30,x)*step(x,1.0);f=max(f,m*(0.45+0.55*z.x));h+=exp(-dot(q,q)/1.6)*step(0.55,z2.x);}
	o=cong(o,vec4(mix(toi*1.3,giua,smoothstep(0.2,0.9,f)),0.86)*f*0.95*vanh_gai);o=cong(o,vec4(sang,0.95)*min(h,1.0)*vanh_gai);
	// vụn vảy: vệt ngang nhỏ, cụm lượn theo cung
	float s=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+3.0),z2=bam(i*4.7+1.0);float cu=floor(i/16.0),g=cu*2.1+t*PI2*0.55+(z.x-0.5)*1.9+1.0;vec2 q=xoay(0.10*sin(i))*(p-vec2(cos(g)*0.86,sin(g))*R*(0.50+0.30*z.y+0.06*sin(t*9.0+i)));s+=(1.0-smoothstep(0.55,1.1,length(q/vec2(3.0+4.0*z2.x,1.25))))*(0.45+0.55*z2.y);}o=tren(vec4(mix(giua,sang,0.72),0.84)*min(s,1.0)*0.84*vun_vay,o);
	// kim từ tâm
	float kk=smoothstep(0.22,0.40,t)*(1.0-smoothstep(0.62,0.80,t)),k=0.0,e0=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong+7.0);float g=(i+z.x*0.8)/30.0*PI2,L=R*(0.45+0.65*z.y)*ra(kk*1.2),x0=L*0.10;vec2 u=vec2(cos(g),sin(g));float x=dot(p,u),w=abs(dot(p,vec2(-u.y,u.x)));k=max(k,(1.0-smoothstep(0.2,1.0,w/(0.35+0.75*x/max(L,1.0))))*step(x0,x)*step(x,L)*(0.06+0.94*pow(clamp(x/max(L,1.0),0.0,1.0),1.4)));}
	o=cong(o,vec4(mau_kim,0.92)*k*0.92*smoothstep(0.0,0.3,kk)*kim_tam);float l=length(p),tia=o_bam(vec2(floor((a+3.1416)*5.0),8.0));o=cong(o,vec4(vec3(1.0,1.0,0.97),0.96)*min(exp(-l/(2.0+5.0*tia*kk))*1.3,1.0)*smoothstep(0.24,0.42,t)*(1.0-smoothstep(0.70,0.90,t))*kim_tam);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
