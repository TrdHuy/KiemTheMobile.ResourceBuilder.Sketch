shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cầu vàng trong lòng rực lửa cam, vành đai nghiêng quét rộng như sao Thổ, gai sáng và mảnh trắng bắn ra, khí rủ xuống rồi tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 70.0, 1) = 50.0; // Cầu rộng
uniform float nghieng_vanh : hint_range(-1.5, 1.5, 0.01) = 0.46; // Vành nghiêng
uniform float cau_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu vàng
uniform float vanh_dai : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành đai
uniform float gai_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai sáng
uniform float ruot_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Ruột lửa
uniform float khi_ru : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí rủ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.42, 0.38, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.90, 0.80, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.84); // Màu sáng
uniform vec3 mau_cam : source_color = vec3(0.90, 0.46, 0.06); // Màu lửa
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),k=ra(t/0.75),R=ban_kinh*mix(0.10,1.04,k),hien=smoothstep(-0.04,0.06,t),hc=smoothstep(0.05,0.15,t),tat=1.0-smoothstep(0.40,0.80,t),n=may(p/8.0+vec2(0.0,t*2.0)),h=min_hat(p/1.4);vec4 o=vec4(0.0),truoc=vec4(0.0);
	// gai
	float f=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float gg=(i+z.x*0.8)/22.0*PI2,L=ban_kinh*(0.9+0.85*z.y)*mix(0.35,1.0,ra(t/0.3));vec2 u=vec2(cos(gg),sin(gg));float x=dot(p,u),y=abs(dot(p,vec2(-u.y,u.x)));f+=(1.0-smoothstep(0.1,1.0,y/(5.0*(1.0-x/L)+0.1)))*step(0.0,x)*step(x,L)*(0.5+0.5*z.x);}o=vec4(mix(sang,giua,smoothstep(0.08,0.24,t)),0.80)*min(f,1.0)*0.62*hien*(1.0-smoothstep(0.34,0.56,t))*gai_sang;
	// vành đai: nửa sau vẽ trước, nửa trước đè lên cầu
	vec2 q=xoay(-nghieng_vanh)*p;q.y/=0.36;float rv=length(q),Rv=ban_kinh*mix(0.40,1.62,ra(t/0.42)),x=rv/Rv,gv=atan(q.y,q.x),vd=(1.0-smoothstep(0.97,1.02,x))*smoothstep(0.50,0.92,x),nv=min_hat(vec2(gv*9.0+40.0,x*7.0));vec4 dv=vec4(mix(mix(toi,mau_cam,0.7),mix(giua,sang,0.6*(1.0-smoothstep(0.1,0.3,t))),smoothstep(0.75,0.97,x)),0.82)*vd*(0.50+0.6*nv)*hien*(1.0-smoothstep(0.28,0.52,t))*vanh_dai;
	if(q.y<0.0)o=cong(o,dv);else truoc=dv;
	// cầu
	float s=r/R;o=cong(o,vec4(mix(toi,giua,0.45+0.4*n),0.70)*(1.0-smoothstep(0.98,1.01,s))*(0.20+0.60*smoothstep(0.50,1.0,s))*(1.0-0.45*smoothstep(0.45,0.70,t))*hc*tat*cau_vang);o=tren(vec4(mix(giua,sang,0.55*(1.0-smoothstep(0.1,0.35,t))+0.15),0.90)*exp(-pow((r-R*0.985)/1.3,2.0))*0.90*(1.0-0.45*smoothstep(0.45,0.70,t))*hc*tat*cau_vang,o);
	vec2 e=p-vec2(0.0,2.0-6.0*t);o=cong(o,vec4(mau_cam,0.82)*(1.0-smoothstep(0.25,1.0,length(e)/(ban_kinh*0.62)+(0.5-n)*0.9))*(0.5+0.4*h)*0.8*smoothstep(0.12,0.28,t)*(1.0-smoothstep(0.78,1.0,t))*ruot_lua);
	o=cong(o,truoc);
	// mảnh trắng văng lên lúc đầu
	float m=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+4.0),z2=bam(i*4.1+4.0);float gg=i*2.39996,s1=ra(t/0.4);vec2 c=xoay(z2.x*6.0+t*4.0)*(p-vec2(cos(gg),sin(gg)*0.85-0.18)*ban_kinh*(0.35+0.95*z.x)*s1);float co=1.6+3.2*z2.y*z2.y;m+=1.0-smoothstep(0.5,1.1,length(vec2(c.x/co,(c.y-c.x*c.x*0.10)/(co*0.42))));}o=tren(vec4(1.0,1.0,0.90,0.90)*min(m,1.0)*0.86*hc*(1.0-smoothstep(0.22,0.40,t))*gai_sang,o);
	// khí rủ xuống hai bên
	float ru=min_hat(vec2(p.x/4.0+9.0,p.y/60.0-t*1.5)),vr=smoothstep(0.55,0.75,ru)*smoothstep(ban_kinh*1.45,ban_kinh*0.9,abs(p.x))*smoothstep(-ban_kinh*0.3,ban_kinh*0.5,p.y)*(1.0-smoothstep(ban_kinh*0.9,ban_kinh*1.6,p.y+ban_kinh*0.4*ru));o=cong(o,vec4(mix(toi,giua,0.5),0.5)*vr*0.56*smoothstep(0.32,0.48,t)*(1.0-smoothstep(0.62,0.84,t))*khi_ru);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
