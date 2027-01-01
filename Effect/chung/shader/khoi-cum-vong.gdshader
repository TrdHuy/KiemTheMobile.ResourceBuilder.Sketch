shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các cụm khói tròn nở dưới đất, vòng vàng mảnh lượn quanh, chùm tia dựng rơi từ đĩa sáng, rồi khói phồng lên và kim bật ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 46.0; // Khói rộng
uniform float cao_dia : hint_range(20.0, 140.0, 1) = 74.0; // Đĩa cao
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói
uniform float vong_luon : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng lượn
uniform float tia_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia dựng
uniform float kim : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim bật ra

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.28, 0.36, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.46, 0.86, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.86, 0.36); // Màu sáng
uniform vec3 mau_vong : source_color = vec3(0.78, 0.56, 0.06); // Màu vòng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,60.0);float hien=smoothstep(-0.02,0.06,t),tat=1.0-smoothstep(0.76,0.99,t),x=smoothstep(0.42,0.62,t);vec4 o=vec4(0.0);
	// khói: nhiều búi tròn, bóng ở mép
	float d=0.0,h=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*4.7+4.0);float g=i*2.4,s=clamp((t-0.30*z2.x+0.08)/0.5,0.0,1.0),R=ban_kinh*(0.16+0.24*z2.y)*(0.55+0.65*ra(s)+0.25*x);vec2 c=vec2(cos(g),sin(g)*0.52-0.18*x)*ban_kinh*(0.62*sqrt(z.y))*(1.0+0.18*x);float l=length(p-c)/R+(may(p/6.0+i)-0.5)*0.55,m=(1.0-smoothstep(0.70,1.0,l))*step(0.001,s);if(m>d*0.6){h=mix(h,(0.45+0.55*l)*(0.6+0.5*z.x),m);}d=max(d,m);}
	float n=may(p/5.0);o=vec4(mix(mix(toi,giua,smoothstep(0.30,0.72,n*0.5+h*0.6)),mix(toi,mau_vong,0.5),x*smoothstep(0.42,0.60,n)*0.8),0.88)*d*mix(0.95,0.72,x)*khoi*hien*tat;
	// vòng lượn nghiêng
	float v=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong);float tl=smoothstep(0.02+0.04*i,0.12+0.04*i,t);vec2 q=xoay(-0.7+i*0.55+t*0.8)*(p+vec2((z.x-0.5)*18.0,18.0+9.0*i))/vec2(1.0,0.34+0.40*z.y);float l=length(q)-ban_kinh*(0.74+0.12*z.x),g=mod(atan(q.y,q.x)-t*8.0-i*1.7,PI2)/PI2;v+=(exp(-l*l/0.9)+0.55*exp(-pow((l+4.0)/0.8,2.0)))*smoothstep(0.0,0.7,g)*tl;}
	o=cong(o,vec4(mix(mau_vong,sang,0.25),0.85)*min(v,1.0)*0.85*vong_luon*(1.0-smoothstep(0.46,0.64,t)));
	// đĩa sáng trên cao và chùm tia
	float td=smoothstep(0.10,0.30,t)*(1.0-smoothstep(0.46,0.58,t));vec2 q=(p+vec2(0.0,cao_dia))/vec2(1.0,0.30);float l=length(q),Rd=ban_kinh*(0.35+0.75*smoothstep(0.12,0.44,t)),xo=exp(-pow((l-Rd)/1.6,2.0))+0.8*exp(-pow((l-Rd*0.52)/1.4,2.0));o=cong(o,vec4(mix(toi,giua,0.6),0.7)*(exp(-l*l/(Rd*Rd*0.9))*0.75+min(xo,1.0)*0.8)*td*tia_dung);
	float c=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong);float w=p.x-(z.x-0.5)*ban_kinh*0.95,y0=-cao_dia-46.0*(1.0-smoothstep(0.08,0.40,t))-14.0*z.y,y1=y0+44.0+46.0*z.y;c+=exp(-w*w*1.5)*smoothstep(y0,y0+22.0,p.y)*(1.0-smoothstep(y1-6.0,y1,p.y));}
	o=cong(o,vec4(mix(mau_vong,sang,0.7),0.88)*min(c,1.0)*0.92*smoothstep(0.06,0.14,t)*(1.0-smoothstep(0.44,0.60,t))*tia_dung);
	float k=0.0,s=ra((t-0.40)/0.42);for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+3.0);float ag=-3.25+(i+z.x*0.7)/11.0*3.6,L=ban_kinh*(0.95+1.15*z.y),a0=L*(0.15+0.70*s),u=dot(p,vec2(cos(ag),sin(ag))),w=abs(dot(p,vec2(-sin(ag),cos(ag)))),m=clamp((u-a0)/(L*1.12-a0),0.0,1.0);k=max(k,(1.0-smoothstep(0.0,0.9*(1.0-m)+0.3,w))*step(a0,u)*step(u,L*1.12));}
	o=cong(o,vec4(mix(mau_vong,sang,0.4),0.8)*k*0.80*kim*smoothstep(0.40,0.50,t)*(1.0-smoothstep(0.72,0.94,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
