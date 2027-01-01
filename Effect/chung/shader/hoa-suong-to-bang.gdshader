shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sương trắng hồng nổ tỏa tia tơ, tơ băng ngọc bật từ tâm, sương rỗng ruột dần thành vành khói mỏng rồi tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 95.0, 1) = 92.0; // Tỏa rộng
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương
uniform float to_bang : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ băng
uniform float loi_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.40, 0.38, 0.40); // Màu đậm
uniform vec3 giua : source_color = vec3(0.66, 0.60, 0.64); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.98); // Màu sáng
uniform vec3 mau_ngoc : source_color = vec3(0.40, 0.76, 0.80); // Màu tơ băng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),R=ban_kinh*mix(0.40,1.0,ra(t/0.42)),hien=smoothstep(0.02,0.14,t),tat=1.0-smoothstep(0.40,0.98,t);vec2 u=vec2(cos(a),sin(a));vec4 o=vec4(0.0);
	float to=min_hat(vec2(abs(a)*34.0+20.0,r/20.0-t*2.0)),n=may(p/11.0+vec2(6.0,6.0+t)),n2=may(u*2.6+vec2(9.0,r/40.0)),y=r/R+(0.5-to)*0.12+(0.5-n2)*0.16,rong=smoothstep(0.26,0.52,t),m=(1.0-smoothstep(0.78,1.02,y))*mix(1.0,smoothstep(0.36,0.80,y),rong);
	o=vec4(mix(toi,giua,smoothstep(0.30,0.72,n*0.85+to*0.15)),0.74)*m*(0.34+0.80*smoothstep(0.12,0.85,n*0.8+to*0.22))*0.62*hien*tat*suong;o=cong(o,vec4(giua,0.7)*smoothstep(0.58,0.80,to)*m*0.12*hien*tat*suong);
	float s=1.0-smoothstep(0.24,0.52,t);o=cong(o,vec4(sang,0.90)*exp(-r*r/(R*R*0.09))*(0.80+0.25*to)*0.98*hien*s*loi_trang);o=cong(o,vec4(sang,0.95)*exp(-r*r/6.0)*smoothstep(0.20,0.34,t)*(1.0-smoothstep(0.62,0.90,t))*loi_trang);
	// tơ băng: sợi gãy ngắn tỏa quanh tâm
	float f=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996,L=R*(0.14+0.30*z.y),r0=R*(0.05+0.24*z2.x);vec2 v=vec2(cos(g),sin(g));f+=(1.0-smoothstep(0.0,1.1,abs(tia_set_d(p,v*r0,v*(r0+L),i,3.5))))*(0.4+0.6*z2.y);}float hb=exp(-pow((r-R*0.30)/(R*0.17),2.0))*smoothstep(0.58,0.74,min_hat(p/1.2+t*2.0));o=cong(o,vec4(mix(mau_ngoc,sang,0.25),0.90)*min(f*0.8+hb*0.75,1.0)*0.90*hien*(1.0-smoothstep(0.46,0.86,t))*to_bang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
