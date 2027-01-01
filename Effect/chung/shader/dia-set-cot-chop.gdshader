shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đĩa lửa nở bung với vành cam rực, bên trong vòng mảnh xoáy và sét vàng, tâm chớp trắng dựng cột sáng, rồi tắt nhanh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 74.0; // Vành rộng
uniform float vanh_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành lửa
uniform float vong_xoay : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng xoáy
uniform float tia_set : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia sét
uniform float cot_chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột chớp

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.48, 0.14, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.48, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.92, 0.52); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// chùm tia sét từ gốc ra n hướng, mỗi tia có một nhánh con; dẹt theo k
float chum_set(vec2 p,float n,float R,float k,float hat){float f=99.0;for(float i=0.0;i<n;i+=1.0){vec2 z=bam(i*3.3+hat);float g=(i+z.x*0.7)/n*PI2,L=R*(0.55+0.45*z.y);vec2 u=vec2(cos(g),sin(g)*k),a=u*L*0.45,c=a+vec2(cos(g+0.7*(z.x<0.5?-1.0:1.0)),sin(g+0.7*(z.x<0.5?-1.0:1.0))*k)*L*0.42;f=min(f,min(tia_set_d(p,vec2(0.0),u*L,i+hat,4.0),tia_set_d(p,a,c,i+hat+40.0,3.0)+0.35));}return f;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,0.70);float r=length(d),g=atan(d.y,d.x),k=smoothstep(-0.05,0.34,t),R=ban_kinh*mix(0.30,0.98,k),hien=smoothstep(0.02,0.16,t),tat=1.0-smoothstep(0.70,0.90,t),n=may(p/6.0+vec2(t*2.0,1.0)),h=min_hat(p/1.4),s=r/R,ng=smoothstep(0.50,0.80,t);vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.25+0.4*n),0.70)*(1.0-smoothstep(0.97,1.0,s))*(0.30+0.35*n+0.25*h)*0.66*hien*tat*vanh_lua;
	float v=exp(-pow((s-0.90)/0.085,2.0));o=cong(o,vec4(mix(giua,sang,(0.75-0.6*ng)*v),0.90)*v*(0.78+0.3*h)*hien*tat*vanh_lua);o=cong(o,vec4(giua,0.5)*exp(-pow((s-1.0)/0.07,2.0))*0.55*hien*tat*vanh_lua);
	// vòng mảnh dở dang xoáy
	float f=0.0;for(float i=0.0;i<4.0;i+=1.0){float q=mod(g-t*(4.0-i)-i*2.0,PI2)/PI2,l=(s-0.24-0.13*i+0.03*sin(g*2.0+i))*R;f+=exp(-l*l/1.1)*smoothstep(0.10,0.6,q)*(1.0-smoothstep(0.94,1.0,q))*0.85;}o=cong(o,vec4(mix(giua,sang,0.25),0.85)*min(f,1.0)*hien*tat*vong_xoay);
	float e=chum_set(p,5.0,R*1.02,0.70,floor(t*5.0)*3.0+hat_giong);o=cong(o,vec4(giua,0.6)*exp(-e*e/10.0)*0.55*hien*tat*tia_set);o=cong(o,vec4(sang,0.95)*(1.0-smoothstep(0.3,1.3,e))*0.92*hien*tat*tia_set);
	// cột chớp và tâm
	float c1=smoothstep(0.10,0.28,t)*(1.0-smoothstep(0.72,0.90,t)),w=mix(2.4,9.0,exp(-pow((t-0.50)/0.10,2.0)));o=cong(o,vec4(mix(giua,vec3(1.0,0.96,0.84),0.65),0.70)*exp(-pow(p.x/w,2.0))*(1.0-smoothstep(0.35,1.0,abs(p.y)/(ban_kinh*1.04)))*0.80*c1*cot_chop);
	float to=min_hat(vec2(abs(atan(p.x,p.y))*12.0,2.0));o=cong(o,vec4(sang,0.8)*exp(-r*r/(R*R*(0.030+0.05*to)))*hien*tat*cot_chop);o=tren(vec4(1.0,1.0,0.92,0.97)*exp(-pow(r/(R*0.135),4.0))*hien*tat*cot_chop,o);o=cong(o,vec4(mix(toi,giua,0.4),0.5)*exp(-r*r/90.0)*0.6*ng*(1.0-smoothstep(0.9,1.0,t))*cot_chop);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
