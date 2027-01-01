shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khói độc lục bốc giữa vành khí cuộn trên đất, hai lưỡi sáng trắng vàng chạy vòng, thêm vành khí đứng phía sau rồi loang tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 66.0; // Vành đất rộng
uniform float vanh_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành đất
uniform float luoi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lưỡi sáng
uniform float vanh_dung : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành đứng
uniform float khoi_giua : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói giữa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.34, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.12, 0.82, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 0.86); // Màu sáng
uniform vec3 mau_vang : source_color = vec3(0.86, 0.90, 0.12); // Màu vàng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,18.0),d=c/vec2(1.0,0.66);float r=length(d),g=atan(d.y,d.x),k=ra(t/0.7),R=ban_kinh*mix(0.56,1.0,k),hien=smoothstep(-0.05,0.08,t),tat=1.0-smoothstep(0.58,0.96,t);vec2 qx=xoay(-t*1.6)*d;float n=may(qx/8.0+3.0),ga=1.0-smoothstep(0.03,0.16,abs(min_hat(vec2(r/3.4-t*3.0,0.0)+qx/14.0)-0.5));vec4 o=vec4(0.0);
	// vành đứng phía sau
	vec2 v=(p-vec2(0.0,mix(-22.0,-36.0,k)))/vec2(1.0,0.92);float Rv=ban_kinh*mix(0.40,0.74,k),lv=length(v),dv=exp(-pow((lv-Rv)/(1.2+3.0*n),2.0))*(0.35+0.75*smoothstep(0.35,0.62,n))*(0.45+0.55*smoothstep(-0.9,0.7,sin(atan(v.y,v.x)*1.0+t*4.0)));o=vec4(mix(giua,sang,0.12),0.80)*dv*0.84*smoothstep(0.05,0.2,t)*tat*vanh_dung;
	// khói giữa
	vec2 kq=p-vec2(0.0,-22.0);float nk=may(p/9.0+vec2(5.0,t*4.0)),kh=1.0-smoothstep(0.20,1.0,length(kq/vec2(0.62,1.1))/(ban_kinh*0.62)+(0.5-nk)*0.6);o=cong(o,vec4(mix(toi,giua,0.4+0.6*nk),0.74)*kh*0.80*hien*(1.0-smoothstep(0.36,0.66,t))*khoi_giua);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o;o=vec4(0.0);
	// vành đất cuộn
	float s=r/R,mk=smoothstep(0.30,0.60,s)*(1.0-smoothstep(0.92,1.14,s+(0.5-n)*0.25));o=cong(o,vec4(mix(mix(toi,giua,0.35+0.8*n),mau_vang,smoothstep(0.55,0.75,n)*0.6),0.82)*mk*(0.32+0.42*n+0.42*ga)*0.78*hien*tat*vanh_dat);o=cong(o,vec4(giua,0.6)*exp(-pow((s-0.90)/0.10,2.0))*0.62*hien*tat*vanh_dat);
	// hai lưỡi sáng: ngoài vàng trắng, trong trắng
	for(float i=0.0;i<2.0;i+=1.0){float Rl=R*(i<1.0?0.90:0.56),b=mod(g+(i<1.0?t*2.2+0.7:-t*1.2-0.0)-(i<1.0?1.1:-1.0)+PI2,PI2)/PI2,cu=smoothstep(0.10,0.34,b)*(1.0-smoothstep(0.48,0.76,b)),w=ban_kinh*(i<1.0?0.070:0.050)*cu+0.3,l=(r-Rl)*mix(0.7,1.0,abs(cos(g)));float e=(1.0-smoothstep(w*0.5,w*1.25,abs(l)))*cu;vec3 m=i<1.0?mix(mau_vang,vec3(1.0,1.0,0.86),smoothstep(0.4,0.95,cu)):sang;o=cong(o,vec4(mix(giua,mau_vang,0.6),0.6)*exp(-l*l/(w*w*3.0+4.0))*cu*0.62*smoothstep(0.08,0.24,t)*(1.0-smoothstep(0.60,0.84,t))*luoi_sang);o=tren(vec4(m,0.95)*e*smoothstep(0.08,0.24,t)*(1.0-smoothstep(0.50,0.80,t))*luoi_sang,o);}
	COLOR=cuoi(tren(net_chung(o,1.0,1.0,1.0),mem))*COLOR.a;
}
