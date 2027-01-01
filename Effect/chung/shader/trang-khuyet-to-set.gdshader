shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vầng trăng khuyết vàng lao tới, phía sau kéo lưới sét cam vàng chằng chịt và vệt gió mảnh. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(10.0, 80.0, 1) = 60.0; // Mũi cách tâm
uniform float nua_cao : hint_range(12.0, 60.0, 1) = 42.0; // Nửa chiều cao
uniform float dai_duoi : hint_range(40.0, 140.0, 1) = 106.0; // Đuôi dài
uniform float luoi_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi trăng
uniform float luoi_set : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưới sét
uniform float vet_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt gió

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.50, 0.24, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.84, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.44); // Màu sáng
uniform vec3 mau_cam : source_color = vec3(0.78, 0.38, 0.02); // Màu lưới sét
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	float H=nua_cao,u=clamp(-x/dai_duoi,0.0,1.0),bx=1.0-smoothstep(0.55,0.98,abs(y)/H);
	// lưới sét: gân của nhiễu gấp khúc, trôi về sau và nối vòng
	float n0=min_hat(vec2((x+t*30.0)/13.0,y/5.0)+3.0),n1=min_hat(vec2((x+t*30.0-30.0)/13.0,y/5.0)+3.0),n=mix(n0,n1,t),m0=min_hat(vec2((x+t*30.0)/5.0,y/9.0)+20.0),m1=min_hat(vec2((x+t*30.0-30.0)/5.0,y/9.0)+20.0),m2=mix(m0,m1,t),ga=max(1.0-smoothstep(0.0,0.06,abs(n-0.5)),1.0-smoothstep(0.0,0.05,abs(m2-0.5))),vl=smoothstep(-4.0,-22.0,x)*(1.0-smoothstep(0.60,1.0,u+(0.5-n)*0.3))*(1.0-smoothstep(0.82,0.98,u))*bx;
	o=vec4(mix(toi,mau_cam,0.6),0.56)*vl*(0.30+0.5*n)*0.40*luoi_set;o=cong(o,vec4(mix(mau_cam,giua,smoothstep(0.35,0.60,u)*0.8),0.84)*ga*vl*(0.30+0.45*smoothstep(0.35,0.7,m2))*luoi_set);
	float vc=smoothstep(0.40,0.55,u)*(1.0-smoothstep(0.70,0.92,u))*(1.0-smoothstep(0.15,0.62,abs(y)/H));o=cong(o,vec4(giua,0.90)*vc*smoothstep(0.42,0.64,n*0.55+m2*0.5)*0.84*luoi_set);
	float f=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float yy=(i-4.0)/4.0*H*0.96,L=dai_duoi*(0.45+0.5*z.x);f+=exp(-pow((y-yy-0.5*sin(t*PI2+i))/0.6,2.0))*smoothstep(-L,-L*0.4,x)*(1.0-smoothstep(-22.0,-8.0,x))*(0.35+0.5*z.y);}for(float i=0.0;i<3.0;i+=1.0){float l=length(vec2(x+30.0+i*13.0,y*0.82))-H*(0.74-0.12*i);f+=0.40*exp(-l*l/0.9)*step(-34.0-i*13.0,x);}o=cong(o,vec4(mau_cam,0.76)*min(f,1.0)*0.72*vet_gio);
	// trăng khuyết: giao của hai vòng tròn
	float r1=length(vec2(x+H*0.98,y))-H,r2=length(vec2(x+H*1.52,y))-H*1.08,tk=(1.0-smoothstep(-0.8,0.8,r1))*smoothstep(-5.0,3.5,r2);o=cong(o,vec4(mau_cam,0.55)*exp(-max(r1,0.0)/2.6)*step(0.0,r1)*smoothstep(-H*1.0,-H*0.3,x)*0.66*luoi_trang);o=tren(vec4(mix(giua,sang,smoothstep(0.0,14.0,r2)*0.6),0.95)*tk*luoi_trang,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
