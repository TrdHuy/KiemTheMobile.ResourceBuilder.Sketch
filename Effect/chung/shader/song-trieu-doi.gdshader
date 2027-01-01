shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hai lớp sóng triều hình lưỡi liềm nối nhau lao tới, bọt trắng trên đầu sóng, vành gió mảnh phía trước, bong bóng ngọc theo sau. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(10.0, 60.0, 1) = 52.0; // Đầu sóng cách tâm
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 55.0; // Sóng rộng
uniform float dau_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Đầu sóng
uniform float vanh_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành gió
uniform float bong_ngoc : hint_range(0.0, 2.0, 0.01) = 1.0; // Bong bóng ngọc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.26, 0.46); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.66, 0.92); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 1.0, 1.0); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.34, 0.86, 0.86); // Màu bong bóng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	// lưỡi liềm: mép trước tròn, lưng lõm, thuôn hai đầu; bọt gợn chạy dọc sóng
	for(float i=0.0;i<2.0;i+=1.0){float R=ban_kinh*(i<1.0?1.0:0.80),x0=(i<1.0?0.0:-ban_kinh*0.46)+1.5*sin(t*PI2+i*2.0);vec2 q=vec2(x-x0+R*0.80,y);float l=length(q/vec2(0.80,1.0))-R,g=atan(q.y,q.x/0.80)/1.25,day_=max(1.0-g*g,0.0),w=R*0.24*day_,bt=min_hat(vec2(g*7.0+i*20.0+30.0,l/7.0)),bt2=may(vec2(g*9.0+60.0+i*9.0,l/9.0+vong(0.3).x)),d=(l+w*0.5)/max(w*0.5,0.3),than=(1.0-smoothstep(0.55,1.15,abs(d)+(0.5-bt2)*0.7))*step(abs(g),1.0)*smoothstep(0.0,0.10,day_);
		o=cong(o,vec4(mix(toi,giua,0.45),0.62)*exp(-pow(d/1.9,2.0))*smoothstep(0.0,0.3,day_)*0.72*dau_song);float kh=smoothstep(0.30,0.62,bt2*0.6+bt*0.45);o=tren(vec4(mix(mix(toi*1.4,giua,kh),sang,smoothstep(0.38,0.66,bt2*0.65+bt*0.45+0.16*(1.0-abs(d)))),0.93)*than*(0.62+0.38*kh)*dau_song,o);}
	float R3=ban_kinh*1.10;vec2 q=vec2(x-7.0+R3*0.80,y);float l=length(q/vec2(0.80,1.0))-R3,g=atan(q.y,q.x/0.8);o=cong(o,vec4(giua,0.8)*(exp(-l*l/0.7)*0.62+exp(-pow((l+R3*0.35)/0.9,2.0))*0.30)*(1.0-smoothstep(0.6,1.1,abs(g)))*(0.5+0.5*sin(g*3.0+t*PI2))*vanh_gio);
	float f=0.0,fq=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float s=fract(z.x+t);vec2 c=vec2(x-mix(-ban_kinh*0.42,-ban_kinh*1.55,s),y-(z.y-0.5)*ban_kinh*1.25*(1.0-0.3*s));float nh=sin(s*3.1416)*(0.5+0.5*z2.x),co=1.0+2.0*z2.y*z2.y;f+=exp(-dot(c,c)/(co*co))*nh;fq+=exp(-dot(c,c)/(co*co*5.0))*nh;}o=cong(o,vec4(mau_ngoc*0.8,0.7)*min(fq,1.0)*0.60*bong_ngoc);o=cong(o,vec4(mix(mau_ngoc,sang,0.35),0.92)*min(f,1.0)*bong_ngoc);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
