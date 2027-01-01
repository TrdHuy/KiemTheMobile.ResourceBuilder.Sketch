shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hoa khí xoáy: các cánh cong viền sáng cuộn quanh lõi trắng, rồi tan ra để lại những mảnh tinh thể văng quanh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 100.0, 1) = 50.0; // Bán kính hoa
uniform float so_canh : hint_range(3.0, 10.0, 1) = 6.0; // Số cánh
uniform float vien_canh : hint_range(0.0, 2.0, 0.01) = 1.0; // Viền cánh
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float manh : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh tinh thể
uniform float quang_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng tím

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.08, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.42, 0.92); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.90, 1.0); // Màu sáng
uniform vec3 mau_vien : source_color = vec3(0.10, 0.80, 0.90); // Màu viền
uniform vec3 mau_tim : source_color = vec3(0.46, 0.12, 0.80); // Màu quầng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),hien=smoothstep(0.03,0.14,t),tat=1.0-smoothstep(0.42,0.64,t),R=ban_kinh*(0.78+0.22*ra(t/0.35)),n=may(p/9.0+vec2(t*2.0,0.0)),h=min_hat(p/1.2);vec4 o=vec4(0.0);
	o=vec4(mau_tim,0.65)*exp(-pow(length(p/vec2(1.45,1.0))/(R*0.88),2.0)*1.2)*0.72*hien*(1.0-smoothstep(0.20,0.50,t))*quang_tim;
	// cánh: mỗi cánh là một cung lệch tâm, cánh sau đè cánh trước
	float g=PI2/so_canh,v=0.0,m=0.0;for(float i=0.0;i<so_canh;i+=1.0){float b=i*g+t*4.6;vec2 c=vec2(cos(b),sin(b))*R*0.34,q=p-c;float l=length(q),rr=R*0.66,ag=mod(atan(q.y,q.x)-b+2.1,PI2)/PI2,e=l-rr;v+=exp(-pow(e/(1.0+1.5*(1.0-ag)),2.0))*(1.0-smoothstep(0.30,0.66,ag))*smoothstep(0.0,0.05,ag);m+=(1.0-smoothstep(-3.0,0.5,e))*exp(e/13.0)*(1.0-smoothstep(0.35,0.75,ag));}
	float tr=1.0-smoothstep(0.92,1.02,r/R);o=tren(vec4(mix(toi,giua,smoothstep(0.35,0.72,n+0.15*m)),0.80)*tr*(0.62+0.30*min(m,1.0))*0.86*hien*tat*(0.85+0.3*(h-0.5)),o);o=cong(o,vec4(mix(mau_vien,sang,0.15),0.85)*min(v,1.0)*(0.55+0.60*h)*hien*tat*vien_canh);
	float sg=0.5+0.5*o_bam(vec2(floor(a*7.0)+40.0,2.0)),k=exp(-r/(5.0+15.0*sg*(1.0-smoothstep(0.12,0.40,t))))*1.7;o=cong(o,vec4(mix(vec3(0.72,0.42,0.90),sang,smoothstep(0.3,0.9,k)*(1.0-smoothstep(0.16,0.42,t))),0.88)*min(k,1.0)*hien*(1.0-smoothstep(0.34,0.60,t))*loi);
	for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.3+2.0);float ag=z.x*PI2+t*0.9,b=R*(0.42+0.52*ra((t-0.2)/0.4)+0.16*z.y);vec2 q=xoay(-(ag+1.2+z2.x*1.6))*(p-vec2(cos(ag),sin(ag))*b);float co=2.2+5.2*z2.y*z2.y,e=abs(q.x)/(co*1.5)+abs(q.y+1.2*sin(q.x*0.8))/(co*0.48);float s=(1.0-smoothstep(0.65,1.15,e))*smoothstep(0.22,0.36,t)*(1.0-smoothstep(0.56+0.36*z.y,0.68+0.31*z.y,t))*manh;o=tren(vec4(mix(mix(toi,giua,0.55)*1.15,sang,step(0.66,z2.y)*0.8*(1.0-smoothstep(0.0,0.6,e))),0.95)*s,o);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
