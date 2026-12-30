shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành gai pha lê mọc hướng ra ngoài trên vòng mây lạnh, bên trong có vòng khí chạy. Lặp được.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 56.0; // Bán kính vành
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 1.0; // Độ nghiêng
uniform float so_gai : hint_range(6.0, 30.0, 1) = 16.0; // Số gai
uniform float dai_gai : hint_range(5.0, 70.0, 1) = 28.0; // Gai dài
uniform float may : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây lạnh
uniform float rong_may : hint_range(8.0, 60.0, 1) = 26.0; // Mây rộng
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí trong
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.11, 0.16, 0.78); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.61, 1.00); // Màu chính
uniform vec3 sang : source_color = vec3(0.91, 0.99, 1.00); // Màu sáng
uniform vec3 mau_vong : source_color = vec3(0.71, 0.36, 0.94); // Màu vòng khí
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float R=ban_kinh,r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	float n=texture(nhieu,q*0.0105+vong(0.05)).r*0.6+texture(nhieu,q*0.025-vong(0.05)+0.3).r*0.4,m=exp(-pow((r-R-rong_may*0.30+(n-0.5)*rong_may*1.2)/(rong_may*0.72),2.0))*(0.45+0.85*n);o=quang(m*may,toi,giua,mix(giua,sang,0.35),0.66);
	if(vong_khi>0.0)for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*3.3+1.0),w=xoay(i*1.1)*q/vec2(1.0,0.90-0.10*z.x);float rw=length(w),s=fract(-atan(w.y,w.x)/PI2+t*(mod(i,2.0)<0.5?1.0:2.0)+z.y),dd=smoothstep(0.15,0.85,s)*(1.0-smoothstep(0.87,1.0,s)),b=(rw-R*(0.84-0.04*i))/(0.7+1.8*dd);o=tren(lop(exp(-b*b)*(0.20+0.9*dd)*vong_khi,mau_vong*0.4,mau_vong,mix(mau_vong,vec3(1.0),0.65),0.86),o);}
	for(float k=-1.0;k<2.0;k+=1.0){float j=mod(floor((g/PI2+0.5)*so_gai)+k+so_gai,so_gai);vec2 z=bam(j*4.7+hat_giong+1.0);float gg=((j+0.3+0.4*z.x)/so_gai-0.5)*PI2,L=dai_gai*(0.62+0.45*z.y)*(0.88+0.12*sin(PI2*(t+z.x)));vec2 v=vec2(cos(gg),sin(gg));float x=(dot(q,v)-R*0.90)/L,y=dot(q,vec2(-v.y,v.x)),w=dai_gai*0.135*(x<0.22?x/0.22:(1.0-x)/0.78)*step(0.0,x)*step(x,1.0),dn=abs(y)-w,a=(1.0-smoothstep(-0.7,0.7,dn))*step(0.05,w),bo=(1.0-smoothstep(0.6,2.0,dn))*step(0.05,w)*dam()*0.45;
		o=tren(vec4(toi*0.55*bo,bo),o);float loe=pow(max(sin(PI2*(t+z.y)),0.0),6.0)*0.5;o=tren(vec4(mix(mix(giua,sang,0.40),vec3(1.0),clamp((y>0.0?0.85:0.12)*(0.4+0.6*x)+loe,0.0,1.0))*a,a*0.95),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*3.1+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=z.x*PI2;s+=dom(q-vec2(cos(gg),sin(gg))*(R*0.75+k*rong_may*1.5*(0.5+z.y)),1.1+1.5*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.75));}
	COLOR=cuoi(o)*COLOR.a;
}
