shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đất nhuốm đen loang rộng, tâm tím nứt nẻ, khói độc lục bốc lên trong vòng khí mảnh rồi hóa khói đen tan dần.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 106.0; // Vùng đen rộng
uniform float cao_khoi : hint_range(40.0, 150.0, 1) = 112.0; // Khói cao
uniform float dat_den : hint_range(0.0, 2.0, 0.01) = 1.0; // Đất đen
uniform float tam_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Tâm tím
uniform float khoi_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói lục
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.05, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.04, 0.50, 0.20); // Màu chính
uniform vec3 sang : source_color = vec3(0.34, 0.86, 0.50); // Màu sáng
uniform vec3 mau_tim : source_color = vec3(0.32, 0.10, 0.56); // Màu tâm
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// chùm tia sét từ gốc ra n hướng, mỗi tia có một nhánh con; dẹt theo k
float chum_set(vec2 p,float n,float R,float k,float hat){float f=99.0;for(float i=0.0;i<n;i+=1.0){vec2 z=bam(i*3.3+hat);float g=(i+z.x*0.7)/n*PI2,L=R*(0.55+0.45*z.y);vec2 u=vec2(cos(g),sin(g)*k),a=u*L*0.45,c=a+vec2(cos(g+0.7*(z.x<0.5?-1.0:1.0)),sin(g+0.7*(z.x<0.5?-1.0:1.0))*k)*L*0.42;f=min(f,min(tia_set_d(p,vec2(0.0),u*L,i+hat,4.0),tia_set_d(p,a,c,i+hat+40.0,3.0)+0.35));}return f;}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,46.0),d=c/vec2(1.0,0.76);float r=length(d),hien=smoothstep(0.02,0.16,t),tat=1.0-smoothstep(0.62,0.96,t),n=may(p/12.0+vec2(0.0,t*3.5)),s=r/ban_kinh;vec4 o=vec4(0.0);
	o=vec4(vec3(0.03,0.035,0.03),1.0)*pow(1.0-smoothstep(0.08,1.0,s),0.95)*0.92*hien*tat*dat_den;float e=chum_set(c,9.0,ban_kinh*1.12,0.72,4.0+hat_giong);o=tren(vec4(0.02,0.03,0.02,1.0)*(1.0-smoothstep(0.2,1.3,e))*0.40*hien*tat*dat_den,o);
	// tâm tím và vết nứt đen
	vec2 q=c/vec2(1.0,0.62);float rt=length(q)/(ban_kinh*0.32);o=tren(vec4(mix(mau_tim,vec3(0.16,0.44,0.62),(1.0-smoothstep(0.2,0.45,t))*0.6*n),0.90)*(1.0-smoothstep(0.40,1.0,rt+(n-0.5)*0.3))*(0.7+0.5*n)*0.92*hien*(1.0-smoothstep(0.60,0.92,t))*tam_tim,o);float e2=chum_set(c,9.0,ban_kinh*0.36,0.62,9.0+hat_giong);o=tren(vec4(0.03,0.01,0.05,0.96)*(1.0-smoothstep(0.4,1.7,e2))*hien*tat*tam_tim,o);
	// khói: chân rộng, thót lên trên, lục hóa đen
	float y=clamp(-c.y/cao_khoi,-0.3,1.0),H=mix(0.62,1.0,ra(t/0.5)),w=ban_kinh*mix(0.36,0.26,clamp(y,0.0,1.0))*(1.0+0.3*sin(y*7.0-t*5.0)*y),kx=abs(c.x-6.0*sin(y*5.0+t*4.0)*y)/w,kh=(1.0-smoothstep(0.30,1.05,kx+(0.5-n)*0.9))*smoothstep(-0.14,0.08,y)*(1.0-smoothstep(0.35*H,0.95*H,y+(0.5-n)*0.4))*(1.0-smoothstep(0.80,0.98,y));float den=smoothstep(0.30,0.52,t);
	o=tren(vec4(mix(mix(giua,sang,0.35*smoothstep(0.55,0.75,n)),vec3(0.05,0.07,0.05),den),0.84)*kh*(0.45+0.65*n)*mix(0.92,0.66,den)*smoothstep(0.02,0.16,t)*(1.0-smoothstep(0.66,1.0,t))*khoi_luc,o);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),2.6))/max(o.a,0.002));o=vec4(0.0);
	// vòng khí mảnh đứng quanh
	float f=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 v=(c+vec2(0.0,22.0+16.0*i))/vec2(1.0,0.86-0.36*i);float l=length(v)-ban_kinh*mix(0.28,0.40,ra(t/0.5)),b=mod(atan(v.y,v.x)-t*5.0-i*2.0,PI2)/PI2;f+=exp(-l*l/1.6)*smoothstep(0.1,0.6,b)*(1.0-smoothstep(0.92,1.0,b));}o=tren(vec4(giua*0.8,0.80)*min(f,1.0)*0.80*hien*(1.0-smoothstep(0.46,0.76,t))*vong_khi,o);COLOR=cuoi(tren(net_chung(o,1.0,1.0,1.0),mem))*COLOR.a;
}
