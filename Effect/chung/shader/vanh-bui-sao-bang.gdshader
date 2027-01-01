shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành bụi trắng cuộn trên đất quanh đĩa vàng trong, cầu sáng tua gai treo phía trên, sao băng lượn cung quanh cầu, vụn đất bắn ra ngoài.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 74.0; // Vành bụi rộng
uniform float vanh_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành bụi
uniform float dia_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa vàng
uniform float cau_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu sáng
uniform float sao_bang : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao băng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.36, 0.08); // Màu đậm
uniform vec3 giua : source_color = vec3(0.90, 0.76, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.82); // Màu sáng
uniform vec3 mau_bui : source_color = vec3(0.76, 0.76, 0.64); // Màu bụi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,14.0),d=c/vec2(1.0,0.66);float r=length(d),R=ban_kinh*mix(0.72,1.04,ra(t/0.9)),hien=smoothstep(0.0,0.36,t),tat=1.0-smoothstep(0.76,1.0,t),n=may(p/8.0+vec2(t*1.2,3.0)),h=min_hat(p/1.4);vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.40+0.25*n),0.62)*(1.0-smoothstep(0.86,1.02,r/R))*(0.62+0.38*smoothstep(0.45,0.80,r/R))*0.46*hien*(1.0-smoothstep(0.55,0.86,t))*dia_vang;
	float e=exp(-pow((r-R)/(ban_kinh*0.20),2.0))*(0.35+0.65*smoothstep(-0.9,0.9,abs(c.x)/R*1.6-0.6));o=cong(o,vec4(mix(mau_bui*0.7,mau_bui*1.15,smoothstep(0.4,0.7,n)),0.80)*e*smoothstep(0.12,0.80,n)*(0.72+0.4*h)*hien*tat*vanh_bui);o=cong(o,vec4(giua,0.7)*exp(-pow((r-R*0.90)/(ban_kinh*0.10),2.0))*smoothstep(0.2,0.95,abs(c.x)/R)*0.38*hien*(1.0-smoothstep(0.55,0.86,t))*dia_vang);
	// vụn đất ngoài cùng
	float f=0.0;for(float i=0.0;i<110.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+5.0);float g=i*2.39996,Rv=ban_kinh*mix(1.30,1.46,t)*(0.95+0.1*z.x);vec2 q=c+vec2(0.0,10.0*z.y*sin(t*3.1))-vec2(cos(g),sin(g)*0.68)*Rv;f+=(1.0-smoothstep(0.5,1.2,length(q)/(0.7+1.3*z2.x*mix(0.5,1.0,t))))*(0.4+0.6*z2.y);}o=cong(o,vec4(mau_bui,0.80)*min(f,1.0)*0.80*hien*tat*vanh_bui);
	// cầu sáng tua gai
	vec2 q=p-vec2(0.0,-42.0);float rc=length(q),g=atan(q.x,q.y),Rc=ban_kinh*0.54,to=min_hat(vec2(abs(g)*15.0,rc/30.0+t)),hc=smoothstep(0.05,0.30,t)*(1.0-smoothstep(0.84,1.0,t));o=cong(o,vec4(mix(toi,giua,smoothstep(0.1,0.45,t)),0.74)*exp(-rc*rc/(Rc*Rc*0.30))*(0.45+0.75*to)*0.92*hc*cau_sang);
	float ga=0.0;for(float i=0.0;i<48.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+9.0);float gg=(i+z.x)/48.0*PI2;vec2 u=vec2(cos(gg),sin(gg));float x=dot(q,u),y=abs(dot(q,vec2(-u.y,u.x))),L=Rc*(0.30+0.50*z.y);ga+=(1.0-smoothstep(0.2,1.0,y/(0.8*(1.0-x/L)+0.12)))*step(0.0,x)*step(x,L)*(0.5+0.5*z.x);}o=cong(o,vec4(sang,0.95)*min(ga+exp(-rc*rc/20.0),1.0)*hc*cau_sang);
	// sao băng lượn cung, đầu sáng đuôi mảnh
	float s=0.0,sq=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+2.0);float Rs=ban_kinh*(0.40+0.17*i);vec2 e=xoay(0.35*sin(i*2.0))*(p-vec2(0.0,-26.0+6.0*i))/vec2(1.0,0.66);float l=(length(e)-Rs)*0.8,b=mod(atan(e.y,e.x)-t*(5.4-0.6*i)-i*1.7,PI2)/PI2;s+=exp(-pow(l/(0.35+0.8*smoothstep(0.72,0.99,b)),2.0))*smoothstep(0.62,0.98,b)*(1.0-smoothstep(0.985,1.0,b));sq+=exp(-l*l/22.0)*smoothstep(0.72,0.98,b)*(1.0-smoothstep(0.985,1.0,b));}
	float bs=smoothstep(0.06,0.20,t)*(1.0-smoothstep(0.80,0.98,t))*sao_bang;o=cong(o,vec4(giua,0.7)*min(sq,1.0)*0.55*bs);o=cong(o,vec4(sang,0.96)*min(s,1.0)*bs);
	float ss=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+3.0),z2=bam(i*5.1);float gg=i*2.39996+t*0.6;vec2 a=c-vec2(cos(gg),sin(gg)*0.66)*R*(0.35+0.6*z.x);ss+=sao4(xoay(0.3)*a*vec2(0.7,1.2),1.1,2.2)*(0.2+0.8*abs(sin(t*7.0+z2.x*6.3)));}o=cong(o,vec4(mix(giua,sang,0.5),0.94)*min(ss,1.0)*hien*(1.0-smoothstep(0.70,0.95,t))*sao_bang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
