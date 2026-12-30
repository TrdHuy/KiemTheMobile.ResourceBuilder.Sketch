shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Âm khí: quầng tối và vết nứt trên đất, khói độc bốc thành cột, vòng khí lan, nét chém quét ngang. "Còn lại" giữ mờ ở khung cuối.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 84.0; // Bán kính mặt đất
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.66; // Độ nghiêng
uniform float quang_dat : hint_range(0.0, 1.5, 0.01) = 1.0; // Quầng trên đất
uniform float vet_nut : hint_range(0.0, 1.5, 0.01) = 0.8; // Vết nứt
uniform float cao_khoi : hint_range(20.0, 200.0, 1) = 110.0; // Chiều cao khói
uniform float khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói
uniform float rong_khoi : hint_range(10.0, 100.0, 1) = 36.0; // Nửa bề rộng khói
uniform float so_vong : hint_range(0.0, 4.0, 1) = 0.0; // Số vòng khí
uniform float nang_vong : hint_range(0.0, 120.0, 1) = 50.0; // Vòng trên cùng nâng cao
uniform float net_chem : hint_range(0.0, 1.5, 0.01) = 0.0; // Nét chém
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float con_lai : hint_range(0.0, 1.0, 0.01) = 0.0; // Còn lại ở khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.24, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.70, 0.32); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 1.0, 0.74); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(0.26, 0.10, 0.46); // Màu quầng đất
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float R=ban_kinh*(0.55+0.45*ra(t/0.5)),r=length(d),env=muot(0.0,0.14,t)*mix(1.0,con_lai,muot(0.52,0.98,t));vec4 o=vec4(0.0),truoc=vec4(0.0);
	float n=texture(nhieu,d*0.0088+vec2(hat_giong,t*0.10)).r*0.6+texture(nhieu,d*0.022-vec2(t*0.12,0.3)).r*0.4;
	float e=(1.0-smoothstep(R*0.15,R*1.02,r+(n-0.5)*R*0.45))*(0.45+0.75*n)*quang_dat;o=mem(e,mau_dat*0.30,mau_dat,mix(mau_dat,vec3(1.0),0.35),0.84);
	if(vet_nut>0.0){float m=0.0,q=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*4.9+hat_giong+3.0);float g=(i+0.7*z.x)/11.0*PI2;vec2 u=vec2(cos(g),sin(g));float l=dot(d,u),den=R*(0.35+0.40*z.y),ng=dot(d,vec2(-u.y,u.x))+gap(l/9.0+i,i*3.0)*6.0*smoothstep(0.0,12.0,l),h=clamp(l/den,0.0,1.0),w=1.5*(1.0-h)+0.2;m=max(m,(1.0-smoothstep(w-0.5,w+0.7,abs(ng)))*step(2.0,l)*step(l,den));q=max(q,exp(-ng*ng*0.045)*(1.0-h)*step(0.0,l)*step(l,den));}
		vec3 md=mix(mau_dat,vec3(1.0),0.25);o=tren(mem(q*0.9*vet_nut,mau_dat*0.6,md,vec3(1.0),0.65),o);o=tren(vec4(mix(md,vec3(1.0),0.45),0.85)*m*min(vet_nut,1.0)*0.8,o);}
	// vòng khí dày, xé theo nhiễu; vòng trên cao mảnh hơn
	for(float i=0.0;i<4.0;i+=1.0){if(i>=so_vong)break;float h=i/max(so_vong-1.0,1.0),Ri=R*mix(0.88,0.58,h)*(0.75+0.25*ra(t/0.8)),y=nang_vong*h*ra(t/0.5);vec2 w=(p+vec2(0.0,y))/vec2(1.0,nghieng);float rw=length(w),g=atan(w.y,w.x),nn=texture(nhieu,vec2(g*0.4775+t*0.7+i*0.3,rw*0.012)).r,b=(rw-Ri+(nn-0.5)*9.0)/mix(R*0.10,2.6,h),v=exp(-b*b)*(0.30+1.0*nn)*(0.75+0.35*sin(g+i*1.7+t*4.0));vec4 c=mem(v*1.25,toi,giua,sang,0.88);if(w.y<0.0)o=tren(c*0.75,o);else truoc=tren(c,truoc);}
	// cột khói: các cụm mềm nối nhau bốc lên, to dần
	if(khoi>0.0){vec2 nh=vec2(texture(nhieu,p*0.0085+vec2(0.0,t*0.35)).r,texture(nhieu,p*0.0085+vec2(0.43,t*0.30)).r)-0.5;float am=0.0,sg=0.0,n2=texture(nhieu,p*0.0135+vec2(0.2,t*0.55)).r*0.6+texture(nhieu,p*0.031+vec2(0.7,t*0.75)).r*0.4;
		for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*5.3+hat_giong+1.0),z2=bam(i*3.1+8.0);float k=clamp((t*1.35-0.35*z.x+0.05),0.0,1.0),h=(i+0.5)/14.0;vec2 c=vec2((z2.x-0.5)*rong_khoi*(1.5-0.6*h)+sin(h*5.0+t*2.5)*rong_khoi*0.22,-cao_khoi*h*(0.45+0.55*ra(k)));float co_=rong_khoi*(0.50+0.30*z2.y)*(1.0-0.30*h)*(0.6+0.4*k);vec2 q=(p-c+nh*co_*1.2)/co_;float v=exp(-dot(q,q)*1.7)*(1.0-0.35*h);am+=v;sg+=v*clamp(0.5-dot(q,normalize(vec2(-0.45,0.62)))*0.55,0.0,1.0);}
		float a=(1.0-exp(-am*1.1*(0.30+1.2*n2)))*min(khoi,1.4)*0.72,s0=clamp(sg/max(am,0.3)*0.85+(n2-0.5)*0.6,0.0,1.0);a=min(a,0.86);o=tren(vec4(mix(mix(toi,giua,smoothstep(0.10,0.62,s0)),sang,smoothstep(0.62,1.0,s0)*0.55)*a,a*0.90),o);}
	o=tren(truoc,o);
	if(net_chem>0.0)for(float i=0.0;i<3.0;i+=1.0){float dau=0.06+0.20*i,k=clamp((t-dau)/0.42,0.0,1.0);vec2 w=xoay(mix(0.62,-0.62,mod(i,2.0))+0.12*i)*(p+vec2(0.0,R*0.12))/vec2(1.0,0.26);float rw=length(w),g=atan(w.y,w.x),s=fract(g/PI2+0.30-k*0.85+i*0.5),dd=smoothstep(0.45,0.95,s)*(1.0-smoothstep(0.97,1.0,s)),b=(rw-R*1.02)/(0.8+4.0*dd);float v=exp(-b*b)*dd*sin(k*3.1416)*net_chem;o=tren(mem(v*1.5,giua,sang,vec3(1.0),0.92),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*7.3+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=clamp((t-0.25*z2.x)/0.75,0.0,1.0),g=i*2.39996;s+=dom(p-vec2(cos(g),sin(g)*nghieng)*R*0.8*sqrt((i+0.5)/22.0)+vec2(0.0,k*cao_khoi*(0.3+0.5*z.y)),1.0+1.3*z2.y)*sin(k*3.1416);}s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(giua,sang,0.8)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
