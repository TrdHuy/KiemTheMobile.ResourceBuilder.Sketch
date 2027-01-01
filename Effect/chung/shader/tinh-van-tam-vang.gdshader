shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Xoáy khí lục trải trên đất, quanh tâm là tơ lam mảnh, tâm vàng bung tia, tay xoáy lúc tỏ lúc mờ.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 115.0, 1) = 60.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.74; // Độ nghiêng
uniform float khi_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí lục
uniform float to_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ lam
uniform float tam_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Tâm vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.03, 0.34, 0.12); // Màu đậm
uniform vec3 giua : source_color = vec3(0.06, 0.78, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.92, 0.10); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.10, 0.46, 0.52); // Màu tơ
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),a=atan(d.y,d.x),y=r/ban_kinh,k=0.5+0.5*cos(t*PI2);vec4 o=vec4(0.0);vec2 q=xoay(1.35*y-t*PI2/5.0)*d,u=q/max(r,0.1);float n=may(vec2(u.x*3.2+20.0,u.y*3.2+y*3.0)),to=min_hat(vec2(abs(atan(q.y,q.x))*16.0+30.0,y*3.5)),to2=min_hat(q/1.7+60.0),to3=min_hat(vec2(abs(atan(q.y,q.x))*10.0+70.0,y*12.0)),vun=0.40+0.95*smoothstep(0.34,0.66,to3),mep=1.0-smoothstep(0.55+0.42*n,0.78+0.42*n,y);
	o=vec4(mix(toi,giua,smoothstep(0.40,0.66,n+0.10*to2)*mix(0.62,1.0,k)),0.74)*mep*(0.30+0.55*n+0.28*to)*mix(0.72,0.96,k)*smoothstep(0.08,0.40,y)*vun*khi_luc;
	float tay=smoothstep(0.56,0.72,n)*smoothstep(0.50,0.66,to*0.5+to2*0.5+0.1);o=cong(o,vec4(giua,0.82)*tay*mep*smoothstep(0.35,0.6,y)*mix(0.35,0.90,k)*vun*khi_luc);
	o=cong(o,vec4(mix(mau_lam*0.7,mau_lam*1.25,smoothstep(0.5,0.8,to)),0.72)*smoothstep(0.44,0.64,to)*exp(-pow((y-0.34)/0.24,2.0))*0.84*to_lam);
	float g0=exp(-r*r/(ban_kinh*ban_kinh*0.040)),tia=smoothstep(0.52,0.74,to)*exp(-y*y*7.0)*smoothstep(0.02,0.10,y);o=cong(o,vec4(mix(giua,sang,0.70),0.88)*min(g0*1.15*(0.6+0.6*to2)+tia*0.95,1.0)*mix(0.80,1.0,k)*tam_vang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
