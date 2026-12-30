shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các cuộn khí xoắn ốc mở ra quanh một vành nằm nghiêng, có đốm sáng ở vành. Hiện dần rồi giữ nguyên, bật "Tan cuối lượt" nếu cần tắt.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 140.0, 1) = 88.0; // Bán kính vành
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.62; // Độ nghiêng
uniform float so_cuon : hint_range(2.0, 8.0, 1) = 6.0; // Số cuộn
uniform float co_cuon : hint_range(0.2, 0.8, 0.01) = 0.46; // Cỡ cuộn
uniform float vong_giua : hint_range(0.0, 1.5, 0.01) = 1.0; // Vành giữa
uniform float bot_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt khí cuối lượt
uniform float tan_cuoi : hint_range(0.0, 1.0, 1) = 0.0; // Tan cuối lượt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.14, 0.44, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.56, 0.90, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 1.0, 0.80); // Màu sáng
group_uniforms;

uniform vec3 mau_vanh : source_color = vec3(0.86, 0.66, 0.12); // Màu vành giữa
void fragment(){
	vec2 p=diem(UV);float env=muot(0.0,0.12,t)*(1.0-tan_cuoi*muot(0.74,1.0,t)),no=0.50+0.50*ra(t/0.6),R=ban_kinh*no;vec4 o=vec4(0.0),truoc=vec4(0.0);vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);
	if(vong_giua>0.0){float n=texture(nhieu,vec2(g*0.4775+t*0.6,r*0.010)).r,Rv=R*0.66,b=(r-Rv)/(R*0.15);o=tren(quang(exp(-b*b)*(0.5+0.7*n)*vong_giua,mau_vanh*0.36,mau_vanh,mix(mau_vanh,vec3(1.0),0.6),0.72),o);o=tren(net_sang(abs(r-Rv*1.10),0.8+0.8*n,mau_vanh*0.36,mau_vanh,mix(mau_vanh,vec3(1.0),0.6),0.9)*min(vong_giua,1.0),o);}
	if(bot_khi>0.0){float s=0.0,k=muot(0.35,0.85,t);for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*3.7+2.0),z2=bam(i*2.9+7.0);float gg=(i+z.x)/34.0*PI2;vec2 e=p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.86+0.30*z.y);float co=1.6+R*0.050*z2.x;s+=exp(-dot(e,e)/(co*co))*0.85;}s=min(s*bot_khi*k,1.0);o=tren(quang(s*(0.6+0.6*texture(nhieu,p*0.03).r),toi,mix(giua,vec3(0.60,0.92,0.80),0.6),mix(sang,vec3(1.0),0.5),0.68),o);}
	for(float i=0.0;i<8.0;i+=1.0){if(i>=so_cuon)break;float gc=(i+0.5)/so_cuon*PI2+0.25*t,ph=cos(gc)<0.0?-1.0:1.0;vec2 c=vec2(cos(gc),sin(gc)*nghieng)*R*0.86-vec2(0.0,R*0.10*(1.0-sin(gc))),e=(p-c)*vec2(ph,1.0);float C=ban_kinh*co_cuon*(0.62+0.38*no),re=length(e),ge=atan(e.y,e.x);if(re>C*1.15)continue;vec4 v=vec4(0.0);
		for(float j=0.0;j<4.0;j+=1.0){float s=fract(-ge/PI2+t*1.2+j*0.09+i*0.21),dm=smoothstep(0.10,0.80,s)*(1.0-smoothstep(0.88,1.0,s)),Ri=C*(1.0-0.17*j)*(0.80+0.20*s),b=(re-Ri)/(0.7+C*0.045*dm);v=tren(lop(exp(-b*b)*dm*(1.10-0.16*j),toi,giua,sang,0.88),v);}
		v*=muot(0.02+0.05*mod(i,3.0),0.22+0.05*mod(i,3.0),t);if(sin(gc)>0.0)truoc=tren(v,truoc);else o=tren(v*0.80,o);}
	o=tren(truoc,o);COLOR=cuoi(o*env)*COLOR.a;
}
