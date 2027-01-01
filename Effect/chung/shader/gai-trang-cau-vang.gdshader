shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gai trắng bùng ra quanh cầu vàng trong, sét rạn trên mặt cầu, viền vàng đổi cam rồi tan trong mây bụi ngả vàng.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 60.0, 1) = 36.0; // Cầu rộng
uniform float gai_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai trắng
uniform float cau_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu vàng
uniform float may_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây bụi
uniform float bui_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.42, 0.36, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.70, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.72); // Màu sáng
uniform vec3 mau_cam : source_color = vec3(0.84, 0.40, 0.06); // Màu viền sau
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// chùm tia sét từ gốc ra n hướng, mỗi tia có một nhánh con; dẹt theo k
float chum_set(vec2 p,float n,float R,float k,float hat){float f=99.0;for(float i=0.0;i<n;i+=1.0){vec2 z=bam(i*3.3+hat);float g=(i+z.x*0.7)/n*PI2,L=R*(0.55+0.45*z.y);vec2 u=vec2(cos(g),sin(g)*k),a=u*L*0.45,c=a+vec2(cos(g+0.7*(z.x<0.5?-1.0:1.0)),sin(g+0.7*(z.x<0.5?-1.0:1.0))*k)*L*0.42;f=min(f,min(tia_set_d(p,vec2(0.0),u*L,i+hat,4.0),tia_set_d(p,a,c,i+hat+40.0,3.0)+0.35));}return f;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),g=atan(p.x,p.y),R=ban_kinh*mix(0.55,1.02,ra(t/0.4)),hc=smoothstep(0.12,0.24,t),tat=1.0-smoothstep(0.60,0.96,t),n=may(p/10.0+vec2(t,6.0)),h=min_hat(p/1.4);vec4 o=vec4(0.0);
	float Rm=ban_kinh*mix(1.0,1.95,ra((t-0.2)/0.7)),ho=smoothstep(0.60,0.95,t);o=vec4(mix(toi,giua,0.30+0.3*n),0.56)*(1.0-smoothstep(0.50,1.0,r/Rm+(0.5-n)*0.7))*mix(1.0,smoothstep(0.5,1.0,r/R),ho)*0.50*smoothstep(0.22,0.40,t)*tat*may_bui;
	// gai: chùm nhọn dài ngắn khác nhau
	float f=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float gg=(i+z.x*0.9)/26.0*PI2,L=ban_kinh*(1.0+1.15*z.y*z.y)*mix(0.72,1.0,ra(t/0.22));vec2 u=vec2(cos(gg),sin(gg));float x=dot(p,u),y=abs(dot(p,vec2(-u.y,u.x)));f+=(1.0-smoothstep(0.15,1.0,y/(4.4*(1.0-x/L)*smoothstep(ban_kinh*0.50,ban_kinh*0.88,x)+0.08)))*step(ban_kinh*0.50,x)*step(x,L);}
	float hg=smoothstep(-0.05,0.10,t)*(1.0-smoothstep(0.30,0.52,t));o=cong(o,vec4(mix(giua,mix(vec3(1.0),giua,smoothstep(0.26,0.42,t)),smoothstep(0.02,0.18,t)),0.92)*min(f,1.0)*hg*gai_trang);
	// cầu trong, viền dày
	float s=r/R;o=cong(o,vec4(mix(toi,giua,0.5),0.66)*(1.0-smoothstep(0.97,1.0,s))*(0.40+0.5*smoothstep(0.4,1.0,s)+0.25*(h-0.5))*0.62*(1.0-0.5*smoothstep(0.45,0.65,t))*hc*tat*cau_vang);o=tren(vec4(mix(mix(giua,sang,0.25),mau_cam,smoothstep(0.50,0.72,t)),0.88)*(exp(-pow((r-R)/1.3,2.0))+0.32*exp(-pow((r-R*0.93)/(R*0.07),2.0)))*0.92*hc*tat*cau_vang,o);
	float e=chum_set(p,7.0,R*1.0,1.0,5.0+hat_giong);o=cong(o,vec4(sang,0.95)*(1.0-smoothstep(0.3,1.4,e))*smoothstep(0.06,0.18,t)*(1.0-smoothstep(0.42,0.60,t))*gai_trang);
	float b=0.0;for(float i=0.0;i<60.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+3.0),z2=bam(i*4.1+4.0);float gg=i*2.39996,s1=ra((t-0.15)/0.8);b+=dom(p-vec2(cos(gg),sin(gg))*ban_kinh*(0.1+1.9*z.x*s1)-vec2(0.0,10.0*t*t),0.55+0.5*z2.x)*(0.3+0.7*abs(sin(t*8.0+z2.y*6.3)));}o=cong(o,vec4(mix(giua,sang,0.4),0.92)*min(b,1.0)*hc*tat*bui_vang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
