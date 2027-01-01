shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Khói bụi tỏa vòng, nửa vòm vàng cam úp trên mặt đất nở lớn, sét trắng nứt tỏa từ tâm, khí vàng quét ra phía trước.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 120.0, 1) = 106.0; // Vòm rộng
uniform float vom : hint_range(0.0, 2.0, 0.01) = 1.0; // Nửa vòm
uniform float set_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Sét trắng
uniform float khoi_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói bụi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.42, 0.34, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.80, 0.70, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.80); // Màu sáng
uniform vec3 mau_cam : source_color = vec3(0.94, 0.58, 0.06); // Màu lõi vòm
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// chùm tia sét từ gốc ra n hướng, mỗi tia có một nhánh con; dẹt theo k
float chum_set(vec2 p,float n,float R,float k,float hat){float f=99.0;for(float i=0.0;i<n;i+=1.0){vec2 z=bam(i*3.3+hat);float g=(i+z.x*0.7)/n*PI2,L=R*(0.55+0.45*z.y);vec2 u=vec2(cos(g),sin(g)*k),a=u*L*0.45,c=a+vec2(cos(g+0.7*(z.x<0.5?-1.0:1.0)),sin(g+0.7*(z.x<0.5?-1.0:1.0))*k)*L*0.42;f=min(f,min(tia_set_d(p,vec2(0.0),u*L,i+hat,4.0),tia_set_d(p,a,c,i+hat+40.0,3.0)+0.35));}return f;}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,14.0);float k=pow(clamp(t/0.60,0.0,1.0),0.72),R=ban_kinh*mix(0.14,1.0,k),hien=smoothstep(-0.04,0.05,t),tat=1.0-smoothstep(0.56,0.94,t),n=may(p/11.0+vec2(t,3.0));vec4 o=vec4(0.0);
	// khói vòng lúc đầu
	vec2 d=c/vec2(1.0,0.64);float r=length(d),g=atan(d.x,d.y),Rk=ban_kinh*mix(0.40,0.62,k);o=vec4(0.74,0.74,0.60,0.72)*exp(-pow((r-Rk)/(ban_kinh*0.12),2.0))*smoothstep(0.28,0.62,n)*0.86*hien*(1.0-smoothstep(0.14,0.34,t))*khoi_bui;
	// khí quét phía trước: vệt tỏa mềm nửa dưới
	float to=min_hat(vec2(abs(g)*15.0+4.0,r/40.0)),kq=smoothstep(-0.05,0.25,c.y/ban_kinh+0.05)*(1.0-smoothstep(0.45,1.0,r/(R*0.92)+(0.5-to)*0.35))*smoothstep(0.10,0.45,r/R);o=cong(o,vec4(mix(vec3(0.62,0.60,0.46),mau_cam,0.35+0.4*n),0.72)*kq*(0.45+0.65*to)*smoothstep(0.08,0.22,t)*tat*khoi_bui);
	// nửa vòm: lõi cam, vành ngoài vàng, mép đáy cắt phẳng
	vec2 v=c/vec2(1.0,0.84);float rv=length(v)/R,cat=1.0-smoothstep(-0.6,0.6,c.y),tr=(1.0-smoothstep(0.985,1.01,rv))*cat;float nh=1.0-0.45*smoothstep(0.40,0.60,t);o=cong(o,vec4(mix(mix(toi,mau_cam,0.85),giua,smoothstep(0.76,0.82,rv)),0.76)*tr*(0.26+0.40*smoothstep(0.05,0.70,rv)+0.18*n)*nh*hien*tat*vom);
	o=tren(vec4(mix(giua,sang,0.55*(1.0-k)+0.1),0.90)*cat*(exp(-pow((rv-0.985)*R/1.4,2.0))+0.75*exp(-pow((rv-0.79)*R/1.1,2.0)))*0.84*nh*hien*tat*vom,o);float lo=min_hat(p/3.2+7.0);o=cong(o,vec4(giua,0.7)*smoothstep(0.62,0.74,lo*0.6+n*0.4)*tr*(1.0-smoothstep(0.7,0.95,rv))*0.62*smoothstep(0.12,0.3,t)*tat*vom);
	float f=chum_set(c-vec2(0.0,-3.0),17.0,R*0.80,0.62,2.0+hat_giong);o=cong(o,vec4(mix(giua,vec3(1.0),0.55),0.5)*exp(-f*f/16.0)*0.26*hien*tat*set_trang);o=tren(vec4(mix(sang,vec3(1.0),0.5),0.96)*(1.0-smoothstep(0.15,0.95,f))*hien*tat*set_trang,o);o=cong(o,vec4(1.0,1.0,0.86,0.9)*exp(-dot(c,c)/(R*R*0.022))*0.80*hien*(1.0-smoothstep(0.25,0.5,t))*set_trang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
