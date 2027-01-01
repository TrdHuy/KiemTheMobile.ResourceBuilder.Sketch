shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu mây lam trắng cuộn kín, phình ra rồi vỡ thành đám mây loang, vụn đá trắng tung bên trong.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 122.0, 1) = 116.0; // Loang rộng
uniform float may_cuon : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây cuộn
uniform float mep_cau : hint_range(0.0, 2.0, 0.01) = 1.0; // Mép cầu
uniform float vun_da : hint_range(0.0, 2.0, 0.01) = 1.0; // Vụn đá

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.22, 0.36, 0.58); // Màu đậm
uniform vec3 giua : source_color = vec3(0.50, 0.66, 0.88); // Màu chính
uniform vec3 sang : source_color = vec3(0.96, 0.99, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float s=ra(t/0.80),R=ban_kinh*mix(0.17,1.0,s*(0.6+0.4*t)),vo=smoothstep(0.24,0.44,t),tat=1.0-smoothstep(0.52,0.99,t);vec2 q=p/(0.45+0.55*s);vec2 u=q+(vec2(may(q/13.0+t),may(q/13.0+31.0-t))-0.5)*16.0;float n=may(u/15.0+vec2(3.0,t*1.2)),n2=may(u/7.5+vec2(17.0,-t)),h=min_hat(p/1.7),gan=exp(-pow(abs(n-0.5)/0.07,1.5));
	vec2 d=p/vec2(1.0,mix(1.0,0.76,vo));float r=length(d)+(may(q/11.0+50.0)-0.5)*ban_kinh*0.62*vo,y=r/R,m=1.0-smoothstep(mix(0.96,0.72,vo),mix(1.01,1.02,vo),y);
	float e=clamp(0.20+1.25*(n2-0.32)+0.35*gan+0.14*(h-0.5),0.0,1.0),rong=mix(1.0,smoothstep(0.02,0.62,y),smoothstep(0.35,0.75,t));vec4 o=vec4(mix(mix(toi,giua,smoothstep(0.15,0.55,e)),sang,smoothstep(0.50,0.92,e)*(1.0-0.45*vo)),0.82)*m*(0.22+0.90*e)*rong*mix(0.95,0.72,vo)*mix(0.35,1.0,tat)*tat;
	o=cong(o,vec4(vec3(0.16,0.56,0.96),0.6)*smoothstep(0.60,0.74,may(q/9.0+80.0))*m*rong*0.45*tat*may_cuon);o=o*may_cuon;o=cong(o,vec4(sang,0.85)*exp(-pow((y-0.965)*R/3.0,2.0))*(0.35+0.65*h)*0.42*(1.0-vo)*mep_cau);
	float f=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996;vec2 c=vec2(cos(g),sin(g)*0.72)*R*0.62*sqrt(z.y)+vec2(0.0,-10.0+34.0*t*t*z2.x),w=xoay(z2.y*6.0+t*2.0)*(p-c);f+=(1.0-smoothstep(0.7,1.1,max(abs(w.x)/(1.4+1.6*z2.x),abs(w.y)/(1.0+0.9*z2.y))))*(1.0-smoothstep(0.64+0.3*z2.x,0.80+0.2*z2.x,t));}o=tren(vec4(sang,0.95)*min(f,1.0)*smoothstep(0.0,0.1,t)*vun_da,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
