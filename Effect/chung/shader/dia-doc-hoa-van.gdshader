shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đĩa độc lục trên đất có hoa văn xoáy quay chậm, vòng răng nhỏ ở tâm, vòng vàng sáng nối nhau loang ra ngoài. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 60.0, 1) = 43.0; // Đĩa rộng
uniform float hoa_van : hint_range(0.0, 2.0, 0.01) = 1.0; // Hoa văn
uniform float vong_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng vàng
uniform float tua_ngoai : hint_range(0.0, 2.0, 0.01) = 1.0; // Tua ngoài

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.40, 0.0); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.92, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(0.74, 1.0, 0.40); // Màu sáng
uniform vec3 mau_vang : source_color = vec3(0.90, 0.94, 0.14); // Màu vòng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=(p-vec2(0.0,4.0))/vec2(1.0,0.76);float r=length(d),g=atan(d.y,d.x),s=r/ban_kinh,h=min_hat(p/1.2);vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.45),0.55)*smoothstep(0.28,0.36,s)*(1.0-smoothstep(0.90,1.05,s))*0.24*hoa_van;
	// bốn hoa văn móc xoáy, quay một phần tư vòng là trùng hình
	float ga=g-t*PI2*0.25,m4=mod(ga,PI2*0.25)-PI2*0.125;vec2 q=vec2(cos(m4),sin(m4))*s-vec2(0.64,0.0);float a1=abs(length(q-vec2(0.02,0.07))-0.17),v1=max(1.0-smoothstep(0.03,0.075,a1+0.05*step(0.10,q.x)*step(q.y,0.0)),1.0-smoothstep(0.05,0.11,length(q-vec2(-0.02,0.07)))),v2=1.0-smoothstep(0.02,0.06,abs(q.y+0.16+0.5*q.x*q.x)),mk=smoothstep(0.38,0.46,s)*(1.0-smoothstep(0.80,0.88,s));
	o=tren(vec4(mix(giua,sang,0.25*h),0.90)*min(v1+v2*0.75,1.0)*mk*(0.72+0.4*h)*hoa_van,o);
	// các vòng: răng quanh tâm, vòng chữ, vành ngoài xù
	float rg=1.0-smoothstep(0.02,0.05,abs(s-0.35)),ra_=step(0.0,sin(g*22.0+t*PI2*2.0))*smoothstep(0.24,0.26,s)*(1.0-smoothstep(0.31,0.33,s));o=tren(vec4(giua,0.92)*max(rg,ra_)*hoa_van,o);float nh=0.5+0.5*sin(PI2*t),v3=exp(-pow((s-0.58)/0.022,2.0))+exp(-pow((s-0.76)/0.020,2.0))+0.8*step(0.35,min_hat(vec2(mod(ga,PI2*0.25)*14.0,s*26.0)))*smoothstep(0.60,0.62,s)*(1.0-smoothstep(0.71,0.73,s));o=cong(o,vec4(mix(giua,sang,0.2),0.86)*min(v3,1.0)*(0.05+0.85*nh*nh)*hoa_van);
	float xu=min_hat(vec2(abs(g)*18.0+4.0,3.0+nh)),e=exp(-pow((s-0.97)/(s<0.97?0.055:0.05+0.10*xu),2.0));o=cong(o,vec4(giua,0.90)*e*(0.65+0.45*h)*hoa_van);o=cong(o,vec4(mix(toi,mau_vang*0.6,0.5),0.4)*exp(-max(s-1.0,0.0)*(7.0-4.5*xu))*step(1.0,s)*(1.0-smoothstep(1.25,1.5,s))*0.50*tua_ngoai);
	// vòng vàng nối nhau loang ra
	float f=0.0;for(float i=0.0;i<3.0;i+=1.0){float k=(i+t)/3.0,Rv=mix(0.86,1.42,k*k*0.6+k*0.4),b=0.35+0.65*smoothstep(-0.6,0.7,cos(g-t*PI2-i*2.0944));f+=exp(-pow((s-Rv)*ban_kinh/(1.5-0.5*k),2.0))*mix(1.0,b*b*b,smoothstep(0.05,0.45,k))*smoothstep(0.0,0.08,k)*(1.0-smoothstep(0.70,1.0,k));}o=tren(vec4(mix(mau_vang,vec3(1.0,1.0,0.72),0.35),0.95)*min(f,1.0)*vong_vang,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
