shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Phi đao sáng lục bay thẳng, thân khí đuôi rung, hai lưỡi con xoay bên cạnh, cung lục ôm mũi, vệt hạt kéo sau. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(10.0, 100.0, 1) = 40.0; // Mũi cách tâm
uniform float dai_duoi : hint_range(30.0, 150.0, 1) = 104.0; // Đuôi dài
uniform float than_dao : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân đao
uniform float luoi_con : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi con
uniform float cung_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Cung lục
uniform float vet_hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt hạt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.46, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.94, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.80); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),m=vec2(-v.y,v.x),p=diem(UV)-b*mui;float x=dot(p,v)/length(b),y=dot(p,m)/length(vec2(sin(huong),cos(huong)*0.77));vec4 o=vec4(0.0);
	float n=min_hat(vec2(x/2.2,y/1.6)),k=t*PI2,s1=sin(k),c1=cos(k);
	o=vec4(mix(toi,giua,0.3),0.5)*(1.0-smoothstep(0.55,1.0,length(vec2((x+30.0)/54.0,y/42.0))))*0.28*than_dao;
	// ba vệt hạt kéo sau
	float f=0.0;for(float i=0.0;i<3.0;i+=1.0){float yy=(i-1.0)*28.0+1.5*s1*(i-1.0),w=(y-yy)/(i==1.0?4.2:2.2),L=dai_duoi*(i==1.0?0.72:0.94);f+=exp(-w*w)*smoothstep(-L,-L*0.30,x)*(1.0-smoothstep(-26.0,-14.0,x))*(0.42+0.9*smoothstep(0.42,0.70,n))*(i==1.0?1.0:0.75);}o=cong(o,vec4(mix(toi,giua,0.75),0.76)*min(f,1.0)*0.88*vet_hat);
	// thân khí rung sau lưỡi, mũi nhọn
	float u=clamp((x+58.0)/58.0,0.0,1.0),wo=4.6*(0.55+0.45*sin(u*3.1416))+2.2*sin(x*0.42+k),nh=(1.0-smoothstep(0.4,1.0,abs(y-1.6*sin(x*0.21+k)*(1.0-u))/wo))*step(-58.0,x)*(1.0-smoothstep(-16.0,-4.0,x));o=cong(o,vec4(mix(giua,sang,0.55+0.4*n),0.86)*nh*smoothstep(-58.0,-32.0,x)*0.92*than_dao);
	vec2 q=xoay(0.85*s1)*vec2(x+15.0,y);float d=abs(q.y+0.10*q.x*0.4)/(3.4*pow(max(1.0-abs(q.x)/17.0,0.0),0.7)+0.1),dao=(1.0-smoothstep(0.6,1.05,d))*step(abs(q.x),17.0);o=cong(o,vec4(giua,0.8)*exp(-(q.x*q.x*0.18+q.y*q.y)/24.0)*0.80*than_dao);o=tren(vec4(mix(giua,sang,0.92),0.97)*dao*than_dao,o);
	// hai lưỡi con lật theo nhịp và cung lục
	for(float i=0.0;i<2.0;i+=1.0){float s=i*2.0-1.0,ph=k+i*2.4;vec2 c=vec2(-30.0+4.0*cos(ph),s*(26.0+3.0*sin(ph)));vec2 w=xoay(s*0.75+0.9*sin(ph))*(vec2(x,y)-c);float e=abs(w.y)/(2.2*max(1.0-abs(w.x)/13.0,0.0)+0.1);o=cong(o,vec4(giua,0.7)*exp(-(w.x*w.x*0.3+w.y*w.y)/10.0)*0.72*luoi_con);o=tren(vec4(mix(giua,sang,0.90),0.95)*(1.0-smoothstep(0.6,1.05,e))*step(abs(w.x),13.0)*luoi_con,o);
		vec2 h=vec2(x+24.0,y-s*13.0);float l=length(h/vec2(1.15,0.9))-22.0-1.5*c1,g=atan(h.y*s,h.x),cu=smoothstep(-0.5,0.4,g)*(1.0-smoothstep(1.3+0.3*s1,2.2,g));o=cong(o,vec4(mix(giua,sang,0.12),0.84)*exp(-pow(l/(0.9+1.6*cu),2.0))*cu*0.86*cung_luc);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
