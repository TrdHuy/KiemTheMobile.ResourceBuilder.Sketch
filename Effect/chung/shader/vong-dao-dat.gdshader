shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cung lửa quét một vòng, vành vàng lớn nhỏ lồng nhau trải trên đất, mảnh sáng chạy dọc vành rồi mờ dần.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 62.0, 1) = 55.0; // Vành ngoài rộng
uniform float cung_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Cung lửa
uniform float vanh_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành vàng
uniform float manh_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.46, 0.38, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.88, 0.78, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.56); // Màu sáng
uniform vec3 mau_cam : source_color = vec3(0.96, 0.56, 0.06); // Màu cung lửa
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,0.72);float r=length(d),g=atan(d.y,d.x),R=ban_kinh*mix(0.86,1.0,ra(t/0.9)),k=smoothstep(0.08,0.28,t),tat=1.0-smoothstep(0.50,1.0,t),h=min_hat(p/1.3),n=may(vec2(cos(g),sin(g))*2.5+vec2(r/9.0,t*2.0));vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.25),0.60)*smoothstep(0.36,0.42,r/R)*(1.0-smoothstep(0.96,1.0,r/R))*0.36*k*tat*vanh_vang;
	// vành trong sáng dày
	float x=(r-R*0.44)/(R*0.26),dm=0.55+0.45*sin(g*2.0-t*7.0);o=cong(o,vec4(mix(mix(mau_cam,giua,0.4),giua,smoothstep(0.2,0.8,x)),0.84)*smoothstep(0.0,0.18,x)*(1.0-smoothstep(0.80,1.05,x))*(0.16+0.72*dm)*(0.35+0.9*n)*0.92*k*tat*vanh_vang);
	o=tren(vec4(mix(giua,mau_cam,0.4),0.88)*(exp(-pow((r-R*0.44)/0.8,2.0))*0.75+exp(-pow((r-R*0.71)/0.8,2.0))*0.70+exp(-pow((r-R*0.985)/0.8,2.0))*0.42)*k*tat*vanh_vang,o);
	// hai cung lửa đối nhau quét vòng
	float b=0.0;for(float i=0.0;i<2.0;i+=1.0){float q=mod(g-t*6.0-i*3.1416,PI2)/PI2;b+=exp(-pow((r-R*0.90)/(0.7+1.5*smoothstep(0.55,0.85,q)),2.0))*smoothstep(0.50,0.78,q)*(1.0-smoothstep(0.90,0.99,q));}o=cong(o,vec4(mix(mau_cam,sang,0.45*min(b,1.0)),0.92)*min(b,1.0)*smoothstep(-0.05,0.05,t)*(1.0-smoothstep(0.80,1.0,t))*cung_lua);
	float f=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float gg=z.x*PI2+t*(2.0+2.0*z2.x),Rm=R*(0.40+0.66*z.y);vec2 e=d-vec2(cos(gg),sin(gg))*Rm;e=xoay(-gg)*e;f+=1.0-smoothstep(0.5,1.2,length(e/vec2(0.8,1.0+2.2*z2.y)))*1.0;f-=0.0;}
	f=0.0;for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float gg=z.x*PI2+t*(2.0+2.0*z2.x);vec2 e=xoay(-gg)*(d-vec2(cos(gg),sin(gg))*R*(0.40+0.66*z.y));f+=(1.0-smoothstep(0.4,1.1,length(e/vec2(0.9,1.0+2.4*z2.y))))*step(z2.x,1.2-t);}o=cong(o,vec4(sang,0.94)*min(f,1.0)*smoothstep(0.0,0.10,t)*(1.0-smoothstep(0.30,0.60,t))*manh_sang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
