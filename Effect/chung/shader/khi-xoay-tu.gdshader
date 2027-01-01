shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khí độc xoáy tụ: hai cánh bụi hạt cuốn vào tâm, bùng thành khối khí sáng có lưỡi bạc, rồi hóa bụi đen tản ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 120.0, 1) = 82.0; // Bán kính xoáy
uniform float bui_xoay : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi xoáy
uniform float khoi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khối khí
uniform float luoi_bac : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi bạc
uniform float bui_den : hint_range(0.0, 1.5, 0.01) = 1.0; // Bụi đen
uniform float manh : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh vụn

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.14, 0.06); // Màu bụi đen
uniform vec3 giua : source_color = vec3(0.08, 0.68, 0.18); // Màu khí
uniform vec3 sang : source_color = vec3(0.72, 1.0, 0.76); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float canh(vec2 p,float g,float R,float day){   // hai cánh lưỡi liềm đối nhau
	float o=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 q=xoay(-(g+i*3.1416))*p-vec2(R*0.30,0.0);float a=atan(q.y,q.x),e=(length(q)-R*0.66)/(day*(0.30+0.70*cos(a*0.62)));o+=exp(-e*e)*(1.0-smoothstep(1.2,2.0,abs(a)));}return min(o,1.0);}
void fragment(){
	vec2 p=diem(UV);float n=min_hat(p/1.3),n1=texture(nhieu,p*0.015+vec2(t*0.3,0.0)).r,n2=may(p/12.0-vec2(0.0,t*3.0)),nx=n1*0.55+n2*0.45;vec4 o=vec4(0.0);
	// bụi xanh cuốn vào
	float s=clamp(t/0.40,0.0,1.0),R=ban_kinh*mix(1.0,0.36,ra(s*0.9)),k=canh(p,0.35+s*3.2,R,R*0.30)*smoothstep(0.0,0.05,t)*(1.0-smoothstep(0.36,0.52,t)),hat=smoothstep(0.60-0.34*k,0.80-0.30*k,n*0.8+n1*0.2);o=vec4(giua,0.60)*k*(0.20+0.62*hat)*0.72*bui_xoay;
	float hs=smoothstep(0.86,0.94,n)*k;o=cong(o,vec4(sang,0.8)*hs*0.85*bui_xoay);
	// bụi đen sau cú bùng
	float s2=clamp((t-0.50)/0.48,0.0,1.0),R2=ban_kinh*mix(0.62,1.08,s2),k2=canh(p,-0.9+s2*1.5,R2,R2*0.30)*smoothstep(0.0,0.16,s2)*(1.0-smoothstep(0.62,1.0,s2)),h2=smoothstep(0.62-0.40*k2,0.78-0.30*k2,n*0.7+n1*0.3);o=tren(vec4(toi*0.6,1.0)*k2*(0.30+0.70*h2)*0.66*bui_den,o);
	// khối khí
	float no=smoothstep(0.28,0.44,t)*(1.0-smoothstep(0.60,0.82,t)),d=length(p)/(ban_kinh*(0.36+0.26*ra((t-0.28)/0.4)))+(0.5-nx)*1.25,e=1.0-smoothstep(0.35,1.05,d);o=tren(vec4(mix(giua*0.62,mix(giua,sang,0.16*smoothstep(0.55,1.0,e)),smoothstep(0.34,0.66,nx)),0.84)*e*no*khoi_khi*0.92,o);
	// lưỡi bạc xoay trong khối
	float lb=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 q=xoay(-(t*9.0+i*0.5))*p/vec2(1.0,0.62);float a=atan(q.y,q.x),u=(a+2.2)/2.9,f=(length(q)-ban_kinh*(0.22+0.07*i))/(0.6+2.4*clamp(u,0.0,1.0)*(1.0-clamp(u,0.0,1.0)));lb+=exp(-f*f)*step(0.0,u)*step(u,1.0)*sin(clamp(u,0.0,1.0)*3.1416);}
	lb=min(lb,1.0)*smoothstep(0.32,0.42,t)*(1.0-smoothstep(0.52,0.64,t))*luoi_bac;o=cong(o,vec4(vec3(0.82,0.90,0.88),0.75)*lb*0.86);
	// mảnh vụn sẫm và đốm vàng nhạt
	float m=0.0,v=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.7+6.0);float g=z.x*PI2+t*1.4;vec2 q=xoay(z2.x*3.0)*(p-vec2(cos(g),sin(g))*ban_kinh*(0.10+0.42*z.y)*(0.8+0.4*t)-vec2(0.0,8.0*t));float b=1.0-smoothstep(0.7,1.3,abs(q.x)/2.3+abs(q.y)/1.0);if(i<22.0)m+=b;else v+=dom(q,1.5);}
	m=min(m,1.0)*smoothstep(0.24,0.36,t)*(1.0-smoothstep(0.86,1.0,t))*manh;v=min(v,1.0)*smoothstep(0.16,0.26,t)*(1.0-smoothstep(0.62,0.78,t))*manh;o=tren(vec4(toi*0.5,1.0)*m*0.90,o);o=cong(o,vec4(0.86,0.88,0.42,0.7)*v*0.72);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
