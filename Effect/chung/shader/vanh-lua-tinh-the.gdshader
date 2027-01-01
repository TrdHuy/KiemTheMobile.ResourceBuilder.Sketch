shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành lửa dẹt viền đốm sáng trên đầu, tinh thể tím lơ lửng ở giữa, tia vàng bắn ra từng nhịp, bụi sao trắng rơi xuống dưới. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(6.0, 40.0, 0.5) = 14.5; // Vành rộng
uniform float cao_da : hint_range(6.0, 60.0, 1) = 21.0; // Tinh thể cao
uniform float roi_xa : hint_range(20.0, 90.0, 1) = 62.0; // Bụi rơi xa
uniform float tam_y : hint_range(-60.0, 40.0, 1) = -20.0; // Vành cao thấp
uniform float vanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành lửa
uniform float tinh_the : hint_range(0.0, 2.0, 0.01) = 1.0; // Tinh thể
uniform float tia : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia bắn
uniform float bui_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.52, 0.28, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.78, 0.22); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.76); // Màu sáng
uniform vec3 mau_da : source_color = vec3(0.46, 0.36, 0.86); // Màu tinh thể
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,tam_y),d=p/vec2(1.0,0.76);float r=length(d),g=atan(d.y,d.x),R=ban_kinh,nh=0.5+0.5*cos(t*PI2);vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.55),0.5)*(0.24*(1.0-smoothstep(R*1.5,R*1.62,r))+0.22*(1.0-smoothstep(R*1.85,R*2.0,r)))*(0.75+0.25*nh)*smoothstep(R*0.35,R*0.95,r)*vanh;
	// nan mảnh trong lòng vành, mờ dần theo nhịp
	float nan=pow(max(abs(cos(g*4.0+t*PI2*0.5)),0.0),40.0)*smoothstep(R*1.7,R*0.4,r);o=cong(o,vec4(giua,0.7)*nan*0.40*nh*vanh);
	// vành chính: đường mảnh có đốm sáng chạy
	float ch=0.5+0.5*cos(g*14.0-t*PI2*2.0);o=cong(o,vec4(mix(toi,giua,0.8),0.85)*exp(-pow((r-R)/2.2,2.0))*0.46*vanh);o=cong(o,vec4(sang,0.96)*exp(-pow((r-R)/(0.65+0.7*ch),2.0))*(0.50+0.55*ch)*vanh);
	// tia bắn ra theo nhịp
	float f=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float a=(i+z.x*0.8)/15.0*PI2,k=fract(t+floor(z.y*3.0)*0.12),s0=R*mix(1.05,2.7,k),L=R*(0.55+0.60*z.x);vec2 u=vec2(cos(a),sin(a));float x=dot(d,u)-s0,y=dot(d,vec2(-u.y,u.x));f+=exp(-pow(y/0.55,2.0))*smoothstep(0.0,2.0,x)*(1.0-smoothstep(L*0.6,L,x))*sin(k*3.1416);}o=cong(o,vec4(giua,0.90)*min(f,1.0)*0.92*tia);
	// bụi sao rơi
	float b=0.0,bx=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong+4.0),z2=bam(i*4.7+2.0);float k=fract(z.x+t);vec2 e=p-vec2((z.y-0.5)*R*1.75+1.5*sin(k*6.0+z2.x*6.0),R*0.55+k*roi_xa*(0.75+0.25*z2.y));float l=sin(k*3.1416)*(0.4+0.6*abs(sin(t*PI2+z2.x*6.3)));b+=exp(-dot(e,e)/(0.30+0.55*z2.x))*l;bx+=sao4(xoay(0.7854)*e,0.4,2.2)*l*step(0.70,z2.y);}o=cong(o,vec4(0.98,0.97,1.0,0.95)*min(b+bx*0.7,1.0)*bui_sao);
	// tinh thể: hình thoi dài, chia mặt sáng tối, quay chậm
	vec2 e=p-vec2(0.0,-cao_da*0.20+0.9*sin(t*PI2));float H=cao_da*0.5,w=cao_da*0.17,y=e.y/H,bd=abs(e.x)/w+(y<-0.25?(-0.25-y)/0.75:max((y+0.25)/1.25,0.0)),qx=e.x/max(w*(1.0-(y<-0.25?(-0.25-y)/0.75:max((y+0.25)/1.25,0.0))),0.1),c=sin(t*PI2)*0.45;float m=1.0-smoothstep(0.90,1.12,bd);
	o=cong(o,vec4(mau_da,0.55)*exp(-dot(e,e*vec2(2.4,0.7))/(H*H*0.9))*0.62*tinh_the);vec3 md=qx<c-0.35?mau_da*0.50:(qx<c+0.35?mix(mau_da,vec3(1.0),0.62):mau_da*0.92);md=mix(md,md*1.25,step(y,-0.25));o=tren(vec4(md,0.97)*m*tinh_the,o);o=cong(o,vec4(0.95,0.92,1.0,0.95)*sao4(e-vec2(0.0,-H*0.95),0.6,4.5)*nh*tinh_the);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
