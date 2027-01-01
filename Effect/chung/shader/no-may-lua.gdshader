shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nổ mây lửa sáu cánh: lõi trắng, vòng gợn vàng trên đất, chùm tia sáng dựng đứng, mây lửa đặc trôi ra rồi mờ.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 170.0, 1) = 124.0; // Cánh mây dài
uniform float so_canh : hint_range(3.0, 10.0, 1) = 6.0; // Số cánh
uniform float may_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây lửa
uniform float tia_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia dựng đứng
uniform float gon : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng gợn
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.85, 0.24, 0.02); // Màu mây sẫm
uniform vec3 giua : source_color = vec3(1.0, 0.52, 0.10); // Màu mây
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.62); // Màu sáng
uniform vec3 mau_gon : source_color = vec3(0.72, 0.72, 0.14); // Màu vòng gợn
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,32.0),d=p/vec2(1.0,0.56);float r=length(d),a=atan(d.y,d.x),hien=smoothstep(0.05,0.16,t),lan=ra(t/0.55);vec4 o=vec4(0.0);
	float n1=texture(nhieu,p*0.012+vec2(0.0,t*0.16)).r,n2=may(p/9.0+vec2(0.0,t*2.0)),nx=n1*0.55+n2*0.45;
	// vòng gợn trên đất và khí vàng
	float Rg=ban_kinh*0.80*(0.45+0.55*lan),g=0.0;for(float i=0.0;i<6.0;i+=1.0){float R=Rg*(0.30+0.14*i),e=(r-R)/(2.0+0.5*i),sg=texture(nhieu,vec2(a*0.4775+i*0.21,i*0.3+t)).r;g+=exp(-e*e)*smoothstep(0.34,0.66,sg);}
	float tg=hien*(1.0-smoothstep(0.42,0.72,t))*gon;o=vec4(mau_gon,0.60)*(1.0-smoothstep(0.35,1.0,r/Rg+(0.5-nx)*0.4))*0.50*tg;o=cong(o,vec4(mix(mau_gon,sang,0.4),0.65)*min(g*0.62,1.0)*tg);
	// kim nhỏ bật quanh lõi
	float gg=PI2/26.0,ka=abs(mod(a+gg*0.5,gg)-gg*0.5)*r,kz=bam(floor(a/gg+0.5)+30.0).x,ki=(1.0-smoothstep(0.2,1.5,ka))*(1.0-smoothstep(0.5,1.0,r/(ban_kinh*(0.32+0.42*kz)*lan)))*hien*(1.0-smoothstep(0.32,0.50,t));o=cong(o,vec4(mau_gon*1.2,0.6)*ki*0.75);
	// sáu cánh mây: mỗi cánh là chuỗi cụm mềm lớn dần ra ngoài
	float m=0.0;for(float i=0.0;i<so_canh;i+=1.0){float b=(i+0.08)/so_canh*PI2;vec2 u=vec2(cos(b),sin(b)*0.62);for(float j=0.0;j<5.0;j+=1.0){vec2 z=bam(i*7.0+j*1.9+hat_giong);float s=(0.12+0.205*j+0.05*z.x)*lan;vec2 q=p-u*ban_kinh*s-vec2(0.0,-10.0*lan*t)-(z-0.5)*9.0;float co=ban_kinh*(0.105+0.016*j)*(0.7+0.5*z.y)*(0.7+0.5*t);m+=exp(-dot(q,q)/(co*co));}}
	float k=smoothstep(0.28,1.25,m*(0.40+1.15*nx))*hien*(1.0-smoothstep(0.62,0.98,t))*may_lua;o=tren(vec4(mix(toi,mix(giua,sang,0.16),smoothstep(0.32,0.68,nx+0.14*(1.0-r/ban_kinh))),0.84)*k*0.86,o);
	// tia dựng đứng
	float td=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.3+2.0);float x=p.x-(z.x-0.5)*ban_kinh*0.62,H=ban_kinh*(0.55+0.65*z.y)*ra((t-0.08)/0.30);td+=exp(-x*x*(0.35+1.3*z2.x))*smoothstep(-H,-H*0.35,p.y)*smoothstep(9.0,-5.0,p.y)*(0.5+0.5*z2.y);}
	td=min(td,1.0)*hien*(1.0-smoothstep(0.56,0.90,t))*tia_dung;o=cong(o,vec4(mix(giua,sang,0.62),0.65)*td*0.88);
	float l=exp(-dot(p,p)/(150.0+500.0*lan))*hien*(1.0-smoothstep(0.38,0.74,t))*loi,l2=exp(-dot(p,p)/3400.0)*hien*(1.0-smoothstep(0.42,0.82,t))*loi;o=cong(o,vec4(mix(giua,sang,0.55),0.5)*l2*0.62);o=cong(o,vec4(mix(sang,vec3(1.0),0.7),0.95)*min(l*1.3,1.0));
	float f=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.3+1.0);f+=dom(p-vec2((z.x-0.5)*ban_kinh*0.7,-ban_kinh*(0.1+0.85*z.y)*t*1.15),0.7+0.7*z2.x)*smoothstep(0.34,0.46,t)*(1.0-smoothstep(0.80,0.97,t));}
	f=min(f,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*f,f*0.8));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
