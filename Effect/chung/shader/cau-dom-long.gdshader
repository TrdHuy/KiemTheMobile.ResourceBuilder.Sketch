shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu khí xanh, trong ruột là lớp mây vàng lỗ chỗ cuộn chậm, kim cương trắng lấp lánh, tia chữ thập xuyên qua.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 61.0; // Bán kính cầu
uniform float co_lo : hint_range(6.0, 40.0, 1) = 17.0; // Cỡ lỗ
uniform float may_ruot : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây trong ruột
uniform float tia_xuyen : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia xuyên
uniform float lap_lanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.40, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.84, 0.28); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 0.86, 0.08); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.02,0.14,t),tat=1.0-smoothstep(0.70,0.97,t),R=ban_kinh*(0.84+0.22*t),r=length(p),y=r/R,a=atan(p.y,p.x);vec4 o=vec4(0.0);
	float cau=smoothstep(0.16,0.34,t)*tat,tr=1.0-smoothstep(0.96,1.02,y);o=vec4(mix(toi,giua,smoothstep(0.55,1.0,y)),0.80)*tr*(0.42+0.50*pow(min(y,1.0),3.0))*cau;
	// mây lỗ chỗ: ô nhiễu, chỗ gần tâm ô thì thủng
	vec2 q=p*(1.0+0.22*y*y)+vec2(9.0*t,-7.0*t);float n=may(q/9.0),d1=9.0;vec2 g=q/co_lo+(n-0.5)*0.55,f=floor(g);for(float i=-1.0;i<2.0;i+=1.0)for(float j=-1.0;j<2.0;j+=1.0){vec2 c=f+vec2(i,j),z=vec2(o_bam(c+20.0),o_bam(c+61.0));d1=min(d1,length(g-c-0.15-0.7*z)/(0.65+0.7*o_bam(c+90.0)));}
	float mep=0.94+0.30*(may(vec2(a*2.6+20.0,3.0+t*2.0))-0.5)+0.14*(1.0-cau),m=smoothstep(0.22,0.50,d1+0.25*(n-0.5))*(1.0-smoothstep(mep-0.22,mep,y)),mt=min_hat(p/2.6+5.0);
	o=tren(vec4(mix(mix(toi,vec3(0.40,0.50,0.02),0.6),sang,smoothstep(0.30,0.75,d1)*(0.55+0.65*mt)),0.90)*m*may_ruot*hien*mix(tat,tat*tat,0.6),o);
	o=cong(o,vec4(giua,0.8)*exp(-pow((y-0.95)/0.05,2.0))*0.44*cau);
	// tia xuyên tâm
	float k=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong);float ag=i<4.0?i*PI2*0.25-1.05-t*0.9:(i+z.x)/10.0*PI2-t*0.6,L=R*(i<4.0?1.62:1.15+0.85*z.y),u=dot(p,vec2(cos(ag),sin(ag))),w=abs(dot(p,vec2(-sin(ag),cos(ag)))),m2=clamp(u/L,0.0,1.0);k=max(k,(1.0-smoothstep(0.0,(i<4.0?2.4:1.2)*(1.0-m2)+0.2,w))*step(0.0,u)*step(u,L)*(1.0-0.75*m2)*(i<4.0?1.0:0.5*step(R*0.8,u)));}
	o=cong(o,vec4(mix(giua,vec3(0.72,1.0,0.90),0.7),0.8)*k*0.80*tia_xuyen*hien*(1.0-smoothstep(0.42,0.78,t)));
	// cụm lấp lánh
	float s=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+2.0);float cu=mod(i,3.0),ag=2.6+cu*2.3-t*1.6;vec2 c=vec2(cos(ag),sin(ag)*0.7)*R*(0.42+0.16*cu)+(z-0.5)*R*0.44;s+=dom(p-c,0.7+1.0*z2.x)*step(0.35,fract(z2.y+t*4.0));}
	o=tren(vec4(vec3(0.96,1.0,0.90),0.96)*min(s,1.0)*lap_lanh*hien*tat,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
