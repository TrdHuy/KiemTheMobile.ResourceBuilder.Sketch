shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lưới nhện độc trên đất, cổ trùng tám chân phát sáng nằm giữa, mạch độc chạy dọc tơ. Tắt "Hiện rồi tắt" thì giữ nguyên hình.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 84.0; // Bán kính lưới
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.66; // Độ nghiêng
uniform float so_soi : hint_range(8.0, 24.0, 1) = 16.0; // Số sợi dọc
uniform float so_vong : hint_range(0.0, 7.0, 1) = 4.0; // Số vòng tơ
uniform float co_trung : hint_range(0.0, 80.0, 1) = 40.0; // Cỡ cổ trùng
uniform float khi_doc : hint_range(0.0, 1.5, 0.01) = 0.9; // Khí độc
uniform float mach_sang : hint_range(0.0, 1.5, 0.01) = 1.0; // Mạch độc
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.24, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.70, 0.32); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 1.0, 0.74); // Màu sáng
uniform vec3 mau_mat : source_color = vec3(1.0, 0.36, 0.10); // Màu mắt và vằn lưng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.12,0.70),vao_ra),R=ban_kinh,r=length(d),g=atan(d.y,d.x);vec4 o=vec4(0.0);
	float n=texture(nhieu,d*0.0088+vong(0.05)).r*0.6+texture(nhieu,d*0.022-vong(0.05)+0.4).r*0.4;o=mem((1.0-smoothstep(R*0.20,R*0.95,r+(n-0.5)*R*0.5))*(0.40+0.9*n)*khi_doc,toi,mix(toi,giua,0.75),giua,0.74);
	float m=0.0,q=0.0,pu=0.0;
	for(float i=0.0;i<24.0;i+=1.0){if(i>=so_soi)break;vec2 z=bam(i*4.9+hat_giong+3.0);float a=(i+0.45*z.x)/so_soi*PI2;vec2 u=vec2(cos(a),sin(a));float l=dot(d,u),den=R*(0.78+0.22*z.y),ng=abs(dot(d,vec2(-u.y,u.x))+sin(l*0.09+z.x*6.0)*1.6),h=clamp(l/den,0.0,1.0),w=mix(1.7,0.4,h),tr=step(0.0,l)*step(l,den);m=max(m,(1.0-smoothstep(w-0.5,w+0.7,ng))*tr);q=max(q,exp(-ng*ng*0.06)*tr*(1.0-0.6*h));float k=fract(t+z.y);pu+=exp(-ng*ng*0.10-pow((l-k*den)/5.0,2.0))*tr*sin(k*3.1416);}
	// tơ ngang võng vào giữa hai sợi dọc
	float vg=abs(fract(g/PI2*so_soi)-0.5)*2.0;for(float i=0.0;i<7.0;i+=1.0){if(i>=so_vong)break;float Ri=R*(0.26+0.60*i/max(so_vong,1.0))*(0.90+0.10*vg*vg)+(n-0.5)*3.0,b=abs(r-Ri);m=max(m,(1.0-smoothstep(0.1,1.2,b))*0.75);q=max(q,exp(-b*b*0.10)*0.6);}
	o=tren(mem(q*0.55,toi,giua,sang,0.55),o);o=tren(vec4(mix(giua,sang,0.45)*m,m*0.95)*0.62,o);pu=min(pu*mach_sang,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.4)*pu,pu*0.85),o);
	if(co_trung>0.0){float C=co_trung,tho=1.0+0.03*sin(t*PI2);vec2 e=p+vec2(0.0,C*0.12);o=tren(mem(exp(-dot(e,e)/(C*C*0.55))*0.95,toi,giua,sang,0.66),o);
		// chân: gập khúc ở khuỷu, bốn chân mỗi bên
		vec2 a=vec2(abs(e.x),e.y);float dc=99.0;for(float i=0.0;i<4.0;i+=1.0){float gg=-0.85+0.52*i;vec2 hg=vec2(cos(gg),sin(gg)*0.85),g0=vec2(C*0.12,(i-1.5)*C*0.08),kh=g0+hg*C*0.42+vec2(0.0,-C*(0.20-0.02*i)),bc=g0+hg*C*(0.88-0.04*abs(i-1.5))+vec2(0.0,C*0.10+sin(t*PI2+i*1.6)*0.8);dc=min(dc,min(doan(a,g0,kh)-C*0.048,doan(a,kh,bc)-C*0.030));}
		float ch=1.0-smoothstep(-0.6,0.8,dc),qc=exp(-max(dc,0.0)*0.38)*0.62;o=tren(vec4(toi*0.35*qc,qc),o);o=tren(vec4(mix(giua,sang,smoothstep(-C*0.045,0.2,dc)*0.85+0.1)*ch,ch*0.95),o);
		vec2 b1=(e-vec2(0.0,C*0.16))/(vec2(0.29,0.31)*C*tho),b2=(e-vec2(0.0,-C*0.20))/(vec2(0.19,0.17)*C);float l1=length(b1),l2=length(b2),w=1.6/C;
		float a1=1.0-smoothstep(1.0-w*2.0,1.0+w*2.0,l1),s1=clamp(0.62-0.45*dot(b1,normalize(vec2(-0.45,0.65)))-0.35*l1*l1,0.0,1.0);vec3 c1=mix(mix(toi*0.8,giua,smoothstep(0.05,0.50,s1)),sang,smoothstep(0.55,1.0,s1)*0.8);float van=exp(-pow((abs(b1.x)-0.26-0.12*sin(b1.y*5.0))*7.0,2.0))*(1.0-smoothstep(0.6,0.85,l1));c1=mix(c1,mau_mat,van*0.8);o=tren(vec4(c1*a1,a1*0.95),o);
		float a2=1.0-smoothstep(1.0-w*3.0,1.0+w*3.0,l2),s2=clamp(0.60-0.45*dot(b2,normalize(vec2(-0.45,0.65)))-0.3*l2*l2,0.0,1.0);o=tren(vec4(mix(mix(toi*0.8,giua,smoothstep(0.05,0.5,s2)),sang,smoothstep(0.55,1.0,s2)*0.7)*a2,a2*0.95),o);
		vec2 m1=(vec2(abs(e.x),e.y)-vec2(C*0.065,-C*0.26))/(C*0.055);float ma=min(exp(-dot(m1,m1)*0.9)*1.3,1.0),mh=exp(-dot(m1,m1)*0.12)*0.5;o=cong(o,vec4(mau_mat*mh,mh*0.4));o=tren(vec4(mix(mau_mat,vec3(1.0,0.95,0.7),ma*0.6)*ma,ma*0.95),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*7.3+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=i*2.39996;s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*0.9*sqrt((i+0.5)/18.0)+vec2(0.0,k*(14.0+22.0*z.y)),1.0+1.2*z2.y)*sin(k*3.1416);}s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.68));}
	COLOR=cuoi(o*env)*COLOR.a;
}
