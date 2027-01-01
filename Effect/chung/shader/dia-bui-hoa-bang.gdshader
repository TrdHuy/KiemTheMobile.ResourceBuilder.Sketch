shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đĩa bụi lam trong viền vệt tỏa, hoa băng nhiều cánh nở rồi tắt ở nhiều chỗ, khói xám mỏng ở giữa, bụi trắng rơi dưới chân.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 94.0, 1) = 88.0; // Đĩa rộng
uniform float dia_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa bụi
uniform float hoa_bang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hoa băng
uniform float khoi_xam : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói xám
uniform float bui_roi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi rơi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.20, 0.70); // Màu đậm
uniform vec3 giua : source_color = vec3(0.18, 0.56, 0.94); // Màu chính
uniform vec3 sang : source_color = vec3(0.72, 0.98, 1.0); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),R=ban_kinh*mix(0.66,1.0,ra(t/0.55)),hien=smoothstep(0.03,0.18,t),tat=1.0-smoothstep(0.70,0.96,t),n=may(p/12.0+3.0),h=min_hat(p/1.5),to=min_hat(vec2(abs(a)*7.5+20.0,r/34.0));vec4 o=vec4(0.0);
	o=vec4(mix(toi*0.85,giua,0.24*n),0.62)*(1.0-smoothstep(0.82,1.0,r/R))*mix(0.95,0.42+0.5*smoothstep(0.35,0.95,r/R),smoothstep(0.35,0.65,t))*(0.62+0.5*n)*0.60*hien*tat*dia_bui;float iv=floor((a+3.1416)*5.4),fv=abs(fract((a+3.1416)*5.4)-0.5);vec2 zv=bam(iv+5.0);float v=step(0.52,zv.x)*(1.0-smoothstep(0.08,0.20+0.10*zv.y,fv))*smoothstep(0.52,0.84,r/R)*(1.0-smoothstep(0.90,1.10,r/R));o=cong(o,vec4(mix(toi,giua,0.45)*1.1,0.84)*v*0.55*hien*tat*dia_bui);
	vec2 q=p-vec2(-6.0,-10.0);o=cong(o,vec4(0.50,0.52,0.62,0.52)*(1.0-smoothstep(0.30,1.0,length(q)/(R*0.62)+(0.5-n)*1.2))*0.42*hien*(1.0-smoothstep(0.45,0.88,t))*khoi_xam);
	o=cong(o,vec4(giua,0.7)*exp(-r*r/(R*R*0.24))*smoothstep(0.34,0.62,h*0.6+n*0.5)*0.95*smoothstep(0.12,0.30,t)*(1.0-smoothstep(0.5,0.74,t))*dia_bui);
	// hoa băng nở lần lượt
	for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.3+2.0);float g=i*2.39996+0.8,s=(t-0.02-0.62*z2.x)/0.42;if(s<=0.0||s>=1.0)continue;vec2 c=p-vec2(cos(g),sin(g))*R*(0.16+0.42*z.x);float l=length(c),b=atan(c.y,c.x),Rh=ban_kinh*(0.16+0.24*z.y)*ra(s*1.6),N=i<3.0?22.0:13.0,id=floor((b/PI2+0.5)*N),fr=abs(fract((b/PI2+0.5)*N)-0.5)*2.0;vec2 w=bam(id+i*30.0);float L=Rh*(0.45+0.55*w.x),ti=(1.0-smoothstep(0.2,1.0,fr*l*3.1416/N/(0.9*(1.0-l/L)+0.25)))*step(l,L),nh=sin(s*3.1416);
		o=cong(o,vec4(giua*0.85,0.7)*exp(-l*l/(Rh*Rh*0.30))*0.62*nh*hoa_bang);o=cong(o,vec4(mix(giua,sang,0.35+0.6*(1.0-l/L)+(i<3.0?0.1:0.0)),0.93)*max(ti,exp(-l*l/7.0))*nh*hoa_bang);}
	float f=0.0;for(float i=0.0;i<120.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+5.0),z2=bam(i*4.1+4.0);float g=0.5+z.x*2.2;vec2 c=vec2(cos(g),sin(g)*0.92)*R*(0.42+0.52*z.y)+vec2(0.0,6.0*t);f+=dom(p-c,0.5+0.45*z2.x)*(0.3+0.7*step(0.4,fract(z2.y+t*2.0)));}o=cong(o,vec4(sang,0.93)*min(f,1.0)*smoothstep(0.08,0.24,t)*(1.0-smoothstep(0.78,0.97,t))*bui_roi);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
