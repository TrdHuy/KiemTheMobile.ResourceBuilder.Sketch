shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đĩa rêu xanh sẫm khảm đốm lam, khe lam tím ở nửa sau, gai cam cong mọc quanh mép và xoay theo đĩa. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 53.0; // Bán kính đĩa
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.71; // Độ nghiêng
uniform float so_gai : hint_range(4.0, 16.0, 1) = 9.0; // Số gai
uniform float mat_reu : hint_range(0.0, 2.0, 0.01) = 1.0; // Mặt rêu
uniform float gai_cam : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai cam
uniform float dom_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm lam
uniform float quang_ngoai : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng ngoài

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.17, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.05, 0.66, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.66, 1.0, 0.38); // Màu sáng
uniform vec3 mau_gai : source_color = vec3(0.86, 0.62, 0.10); // Màu gai
uniform vec3 mau_dom : source_color = vec3(0.22, 0.94, 0.72); // Màu đốm
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),a=atan(d.y,d.x),y=r/ban_kinh,kn=0.5-0.5*cos(t*PI2);vec4 o=vec4(0.0);vec2 q=xoay(-t*PI2/so_gai)*d;float w0=PI2/so_gai;vec2 qm=vec2(mod(a-t*w0,w0),r);
	float mep=may(vec2(cos(a),sin(a))*3.0+vong(0.35)+9.0);o=vec4(mix(toi,giua,0.35),0.45)*(1.0-smoothstep(1.02,1.30+0.24*mep,y))*0.42*quang_ngoai;
	// rêu: nhiễu trong một múi rồi lặp quanh, nên xoay một múi là nối vòng
	float gx=qm.x/w0,n1=min_hat(vec2(gx*9.0+3.0,r/2.0)),n2=min_hat(vec2((gx-1.0)*9.0+3.0,r/2.0)),n=mix(n1,n2,gx),m1=may(vec2(gx*5.0+3.0,r/6.0)),m2=may(vec2((gx-1.0)*5.0+3.0,r/6.0)),m=mix(m1,m2,gx),dia=1.0-smoothstep(0.97,1.01,y);
	o=tren(vec4(mix(toi,giua,smoothstep(0.42,0.80,n*0.65+m*0.45)*(0.35+0.65*smoothstep(0.30,0.80,y))),0.95)*dia*smoothstep(0.24,0.36,y)*0.93*mat_reu,o);o=tren(vec4(vec3(0.20,0.24,0.22),0.70)*(1.0-smoothstep(0.26,0.36,y))*0.80*mat_reu,o);
	// nửa sau: khe lam tím và các vòng bậc
	float sau=smoothstep(0.10,-0.55,d.y/ban_kinh),vong_b=0.0;for(float i=0.0;i<4.0;i+=1.0){float l=(y-0.36-0.12*i)*ban_kinh/0.8;vong_b+=exp(-l*l);}float khe=smoothstep(0.72,0.95,abs(sin(a*17.0)));o=tren(vec4(mix(vec3(0.04,0.10,0.30),vec3(0.12,0.16,0.62),khe),0.90)*sau*dia*smoothstep(0.34,0.42,y)*(1.0-smoothstep(0.70,0.86,y))*0.66*mat_reu,o);o=cong(o,vec4(giua,0.7)*min(vong_b,1.0)*dia*(0.22+0.38*sau)*0.8*mat_reu);
	o=cong(o,vec4(mix(giua,sang,0.5),0.7)*exp(-pow((y-0.99)*ban_kinh/1.1,2.0))*0.50*mat_reu);
	float rn=exp(-pow((mod(a*so_gai/PI2-t+0.3,1.0)-0.5)*w0*r/1.0,2.0))*smoothstep(0.12,0.3,y)*(1.0-smoothstep(0.3,0.42,y));o=cong(o,vec4(vec3(0.62,0.72,0.66),0.6)*rn*0.55*mat_reu);
	// đốm lam sáng
	float f=0.0,fq=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.3+2.0);float g=i*2.39996,s=0.5+0.5*sin(t*PI2+z2.x*6.3);vec2 c=p-vec2(cos(g),sin(g)*nghieng)*ban_kinh*(0.60+0.36*sqrt(z.x));float l=dot(c,c);f+=exp(-l/(1.8+2.4*z2.y))*(0.35+0.65*s);fq+=exp(-l/12.0)*(0.35+0.65*s);}o=cong(o,vec4(mau_dom*0.7,0.7)*min(fq,1.0)*0.62*dom_lam);o=cong(o,vec4(mix(mau_dom,vec3(1.0),0.55),0.95)*min(f,1.0)*dom_lam);
	// lưỡi sáng lượn trong mặt đĩa
	float ls=0.0;for(float i=0.0;i<3.0;i+=1.0){float g=mod(a-t*w0-i*w0*3.0-1.2*y+3.1416,PI2)-3.1416,l=(y-0.52-0.10*sin(g*1.5))*ban_kinh;ls+=exp(-pow(l/(2.6*max(0.0,1.0-abs(g)/0.55)+0.2),2.0))*step(abs(g),0.55);}o=cong(o,vec4(mix(giua,sang,0.70),0.85)*min(ls,1.0)*kn*0.85*mat_reu);
	// gai cam cong quanh mép
	float s=mod(a-t*w0+w0*0.5,w0)-w0*0.5,x=(y-0.84)/0.52,uon=0.30*x*x*w0*0.9,e=(s-uon)*r,w=3.8*pow(max(1.0-x,0.0),0.8),g=(1.0-smoothstep(w*0.5,w+0.5,abs(e)))*step(0.0,x)*step(x,1.0);o=tren(vec4(mix(mau_gai*0.75,mix(mau_gai,vec3(1.0,0.96,0.40),0.5),1.0-smoothstep(0.0,0.7,x)),0.95)*g*(0.34+0.64*kn)*gai_cam,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
