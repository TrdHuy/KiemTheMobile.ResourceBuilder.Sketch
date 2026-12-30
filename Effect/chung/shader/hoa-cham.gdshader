shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành hoa kim châm: chùm châm nhỏ kết thành vòng, kim châm từ tâm phóng ra giữa lượt. Khung đầu và khung cuối đều đủ hình.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 62.0; // Bán kính vành
uniform float det : hint_range(0.4, 1.4, 0.01) = 1.15; // Tỉ lệ cao trên rộng
uniform float so_chum : hint_range(6.0, 24.0, 1) = 16.0; // Số chùm châm
uniform float dai_cham : hint_range(8.0, 50.0, 1) = 26.0; // Độ dài châm
uniform float phong_kim : hint_range(0.0, 1.5, 0.01) = 1.0; // Kim phóng từ tâm
uniform float khi_mau : hint_range(0.0, 1.5, 0.01) = 0.7; // Khí màu
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.36, 0.32); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.84, 0.74); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 1.0, 0.98); // Màu sáng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,det);float r=length(q),R=ban_kinh,n=texture(nhieu,q*0.010+vong(0.05)).r*0.6+texture(nhieu,q*0.025-vong(0.05)+0.4).r*0.4;vec4 o=vec4(0.0);
	float b=(r-R)/(R*0.24),k0=(r-R*0.55)/(R*0.5);o=mem((exp(-b*b)*(0.40+0.9*n)+0.18*exp(-k0*k0)*n)*khi_mau,toi,giua,sang,0.62);
	float m=0.0,mq=0.0,s=0.0;
	for(float i=0.0;i<24.0;i+=1.0){if(i>=so_chum)break;vec2 z=bam(i*4.7+hat_giong+2.0);float g=(i+0.6*z.x)/so_chum*PI2+sin(t*PI2)*0.05,nhip=0.80+0.20*sin(PI2*(t+z.y));vec2 c=vec2(cos(g),sin(g)*det)*R*(0.93+0.14*z.y),e=p-c;
		for(float j=0.0;j<6.0;j+=1.0){vec2 y=bam(i*6.0+j*1.7+31.0);float a=g+(j-2.5)*0.52+(y.x-0.5)*0.4;vec2 u=vec2(cos(a),sin(a));float L=dai_cham*(0.45+0.60*y.y)*nhip*(1.0-0.10*abs(j-2.5)),l=dot(e,u),h=clamp(l/L,0.0,1.0),ng=abs(dot(e,vec2(-u.y,u.x))),w=1.15*(1.0-h)+0.1;m=max(m,(1.0-smoothstep(w-0.4,w+0.7,ng))*step(0.0,l)*step(l,L));mq=max(mq,exp(-ng*ng*0.10)*(1.0-h)*step(0.0,l)*step(l,L));}
		vec2 v=abs(e);s+=(exp(-dot(v,v)*0.18)+0.6*exp(-v.x*0.9-v.y*0.2)+0.6*exp(-v.y*0.9-v.x*0.2))*(0.35+0.65*pow(0.5+0.5*sin(PI2*(t*2.0+z.x)),2.0));}
	o=tren(mem(mq*0.85,toi,giua,sang,0.72),o);o=tren(vec4(mix(giua,sang,0.70),0.90)*m*0.92,o);
	if(phong_kim>0.0){float ph=bien(0.42,0.60)*muot(0.18,0.42,t),d=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong+17.0);float g=(i+0.7*z.x)/26.0*PI2,k=clamp((t-0.22)/0.45,0.0,1.0),den=R*(0.55+0.45*z.y)*ra(k),tu=den*k*0.6;vec2 u=normalize(vec2(cos(g),sin(g)*det));float l=dot(p,u),h=clamp((l-tu)/max(den-tu,1.0),0.0,1.0),ng=abs(dot(p,vec2(-u.y,u.x))),w=1.1*sin(3.1416*pow(h,0.7));d=max(d,(1.0-smoothstep(w-0.3,w+0.6,ng))*step(tu,l)*step(l,den)*step(0.01,w));}
		d*=ph*min(phong_kim,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.5),0.92)*d,o);float ch=min(exp(-r*r/(R*R*0.020))*ph*phong_kim,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*ch,ch*0.8),o);}
	s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.72));
	COLOR=cuoi(o)*COLOR.a;
}
