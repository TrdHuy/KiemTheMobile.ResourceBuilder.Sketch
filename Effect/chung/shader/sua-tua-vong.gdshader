shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lõi sáng lam như con sứa vươn tua cong, chồng vòng tơ xanh hạ quanh thân, mặt đất gợn vệt sáng, sao vàng văng ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 69.0; // Vòng rộng
uniform float so_tua : hint_range(6.0, 34.0, 1) = 22.0; // Số tua
uniform float vong_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng tơ
uniform float tua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tua
uniform float gon_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Gợn đất
uniform float sao_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.44, 0.14); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.78, 0.16); // Màu chính
uniform vec3 sang : source_color = vec3(0.70, 1.0, 1.0); // Màu sáng
uniform vec3 mau_loi : source_color = vec3(0.18, 0.52, 0.58); // Màu lõi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.02,0.12,t),tat=1.0-smoothstep(0.72,0.98,t),l0=length(p);vec4 o=vec4(0.0);
	// gợn đất: vệt ngang ngắn
	vec2 d=(p-vec2(0.0,46.0))/vec2(1.0,0.46);float r=length(d),R=ban_kinh*(0.70+1.0*ra(t/0.6)),n=min_hat(vec2(p.x/7.0,p.y/2.0)+vec2(0.0,t*3.0));o=vec4(mix(toi,giua,smoothstep(0.66,0.86,n)*0.6),0.80)*smoothstep(0.52,0.70,n+0.22*exp(-r*r/(R*R*0.30)))*(1.0-smoothstep(0.45,1.0,r/R))*0.88*smoothstep(0.10,0.30,t)*tat*gon_dat;
	o=cong(o,vec4(giua,0.7)*exp(-dot(d,d)/420.0)*0.85*smoothstep(0.26,0.46,t)*tat*gon_dat);
	// chồng vòng tơ, từ trên hạ xuống
	float v=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float y=mix(-52.0,22.0,i/11.0)*mix(1.12,0.62,t)-4.0+8.0*z.x,g0=smoothstep(0.0,0.10,t)*(1.0-smoothstep(0.30+0.042*i,0.44+0.042*i,t));vec2 q=xoay((z.y-0.5)*0.24)*(p-vec2((z.x-0.5)*8.0,y))/vec2(1.0,0.40);float l=length(q)-ban_kinh*(0.86+0.18*z.y),g=mod(atan(q.y,q.x)-t*7.0-z.x*6.0,PI2)/PI2;v+=exp(-l*l/1.1)*smoothstep(0.0,0.55,g)*(1.0-smoothstep(0.90,1.0,g))*g0*(0.4+0.6*z.x);}
	o=cong(o,vec4(mix(giua,vec3(0.72,0.96,0.42),0.35),0.82)*min(v,1.0)*0.86*vong_to);
	// tua sứa
	float s=ra((t-0.04)/0.50),f=0.0,e0=0.0;for(float i=0.0;i<so_tua;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.3+9.0);float g=i*2.39996,L=ban_kinh*(0.45+0.80*z.x)*s;vec2 b=vec2(cos(g),sin(g)*0.92),m=vec2(-b.y,b.x);float x=dot(p,b)/max(L,1.0),k=(z.y-0.5)*1.5,y=dot(p,m)-k*L*x*x*1.05-sin(x*7.0+t*7.0+i)*1.8*x;if(x>0.0&&x<1.0)f=max(f,exp(-y*y/(1.4-0.7*x))*(1.0-0.45*x));vec2 c=b*L+m*(k*L*1.05+sin(7.0+t*7.0+i)*1.8);e0+=exp(-dot(p-c,p-c)/(2.0+3.0*z2.x));}
	o=cong(o,vec4(mix(mau_loi,mix(giua,sang,0.5),smoothstep(0.3,1.0,l0/ban_kinh)),0.85)*min(f+e0*0.8,1.0)*0.90*tua*hien*tat);
	float a=atan(p.y,p.x),q=exp(-l0/(ban_kinh*0.15*(0.7+0.7*o_bam(vec2(floor(a*8.0)+60.0,1.0)))));o=cong(o,vec4(mau_loi,0.7)*exp(-l0*l0/(ban_kinh*ban_kinh*0.20))*0.42*hien*tat);o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.95)*min(q*1.6,1.0)*hien*(1.0-smoothstep(0.30,0.62,t)));
	float w=0.0;for(float i=0.0;i<13.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+5.0),z2=bam(i*4.1+1.0);float g=z.x*PI2;vec2 c=p-vec2(cos(g),sin(g)*0.72-0.10)*ban_kinh*(0.30+0.85*z.y)*(0.5+0.8*t),b=abs(c);w+=(dom(c,1.4)+0.8*exp(-b.x*1.1-b.y*0.34)+0.8*exp(-b.y*1.1-b.x*0.34))*step(0.10+0.35*z2.x,t);}
	o=cong(o,vec4(1.0,0.84,0.22,0.92)*min(w,1.0)*sao_vang*(1.0-smoothstep(0.80,1.0,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
