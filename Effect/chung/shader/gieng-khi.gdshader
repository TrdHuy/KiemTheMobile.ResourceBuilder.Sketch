shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Miệng giếng chân khí: mặt gương tròn, vành răng sáng, tia khí tỏa ra ngoài; có thể dựng thành tường nước quanh người. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(15.0, 110.0, 1) = 38.0; // Bán kính vành
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.7; // Độ nghiêng
uniform float mat_guong : hint_range(0.0, 1.5, 0.01) = 0.8; // Mặt gương
uniform float vanh : hint_range(0.0, 1.5, 0.01) = 1.0; // Vành sáng
uniform float rang : hint_range(0.0, 48.0, 1) = 28.0; // Số răng quanh vành
uniform float tia_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia khí tỏa
uniform float tam_tia : hint_range(1.1, 3.0, 0.01) = 1.8; // Tầm tia, theo bán kính
uniform float tuong : hint_range(0.0, 140.0, 1) = 0.0; // Tường nước cao
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.7; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.06, 0.20, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.56, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.78, 0.94, 1.0); // Màu sáng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
// một nửa tường nước: phia = -1 là phía sau người, 1 là phía trước
vec4 mat_tuong(vec2 p,float R,float cao_,float phia){
	float c=clamp(p.x/R,-1.0,1.0),day_=sqrt(1.0-c*c)*R*nghieng*phia,h=(day_-p.y)/cao_,g=asin(c)/PI2*phia;if(abs(p.x)>R)return vec4(0.0);
	float n1=texture(nhieu,vec2(g*3.0,h*0.22+t)).r,n2=texture(nhieu,vec2(g*11.0+0.4,h*0.35+t*2.0)).r,n3=texture(nhieu,vec2(g*4.0+0.1,0.3)).r,dinh=0.55+0.55*n3;
	float e=(0.34+1.30*smoothstep(0.30,0.80,n1*0.45+n2*0.55))*smoothstep(-0.02,0.05,h)*(1.0-smoothstep(dinh*0.15,dinh,h));
	return mem(e*0.95,toi,giua,sang,mix(0.40,0.62,phia*0.5+0.5));
}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.12,0.62),vao_ra),R=ban_kinh*mix(1.0,0.45+0.60*ra(t/0.6),vao_ra),r=length(d),g=atan(d.y,d.x),x=r/R,G=g/PI2;vec4 o=vec4(0.0);
	float n=texture(nhieu,d*0.010+vong(0.05)).r*0.6+texture(nhieu,d*0.024-vong(0.04)+0.4).r*0.4;
	// tia khí: sợi dài ngắn khác nhau, thở theo nhịp
	if(tia_khi>0.0){float a1=texture(nhieu,vec2(G*3.0,0.2+0.03*sin(t*PI2))).r,a2=texture(nhieu,vec2(G*16.0+0.5,0.7+x*0.05+0.04*cos(t*PI2))).r,h=(x-1.0)/(tam_tia-1.0),den=0.30+0.95*a1,s=smoothstep(0.36,0.72,a2*0.65+a1*0.35);
		float nen=exp(-max(h,0.0)*2.4)*(0.45+0.75*n);o=mem(nen*0.72*step(0.6,x)*(1.0-smoothstep(0.7,1.0,h))*tia_khi,toi,mix(toi,giua,0.8),giua,0.58);
		float e=s*smoothstep(-0.02,0.10,h)*(1.0-smoothstep(den*0.45,den,h))*(1.0-smoothstep(0.85,1.0,h));o=tren(mem(e*tia_khi*1.05,toi,giua,sang,0.85),o);
		float k=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong),z2=bam(i*2.3+8.0);float gg=(i+0.8*z.x)/12.0*PI2,c=cos(g-gg),l=r*c-R,ng=abs(r*sin(g-gg)),dai_=R*(tam_tia-1.0)*(0.45+0.5*z.y)*(0.86+0.14*sin(t*PI2+z2.x*6.0)),hh=clamp(l/dai_,0.0,1.0);k=max(k,(1.0-smoothstep(0.0,0.5+1.5*(1.0-hh),ng))*step(0.0,l)*step(l,dai_)*step(0.0,c));}o=tren(vec4(mix(sang,vec3(1.0),0.4),0.9)*k*min(tia_khi,1.0)*0.9,o);}
	if(tuong>0.0)o=tren(mat_tuong(p,R*1.02,tuong*mix(1.0,0.35+0.65*ra(t/0.4),vao_ra),-1.0),o);
	float tr=1.0-smoothstep(R-1.0,R+1.0,r);
	if(mat_guong>0.0){float e=0.22+0.42*x*x*x+0.42*(n-0.35)+0.10*smoothstep(0.0,1.0,-d.y/R);o=tren(vec4(tong(clamp(e,0.0,0.72),toi,giua,sang),0.92)*tr*min(mat_guong,1.0)*0.68,o);
		for(float i=0.0;i<2.0;i+=1.0){float k=fract(t+i*0.5),b=(x-k*0.92)/0.035;o=tren(mem(exp(-b*b)*sin(k*3.1416)*0.55*mat_guong,toi,giua,sang,0.55)*tr,o);}}
	if(rang>0.0){float a=(fract(G*rang+0.5)-0.5)/rang*PI2*r,h=(r-R*1.03)/(R*0.17),nh=0.6+0.4*sin(floor(G*rang+0.5)*2.4+t*PI2),w=(R*0.055+0.4)*(1.0-clamp(h,0.0,1.0)),e=(1.0-smoothstep(w-0.4,w+0.8,abs(a)))*step(0.0,h)*step(h,1.0);o=tren(vec4(mix(giua,sang,0.75)*e,e*0.92)*nh*min(vanh,1.0),o);}
	if(vanh>0.0){o=tren(net_sang(abs(r-R),1.5+R*0.012,toi,giua,sang,1.0)*min(vanh,1.0),o);o=tren(net_sang(abs(r-R*0.90),0.7,toi,giua,sang,0.6)*min(vanh,1.0),o);
		float lo=pow(max(cos(g-t*PI2),0.0),10.0)+pow(max(cos(g-t*PI2+3.1416),0.0),10.0),q=exp(-pow((r-R)/3.2,2.0))*lo;o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*q,q*0.7)*min(vanh,1.0));}
	if(tuong>0.0)o=tren(mat_tuong(p,R*1.02,tuong*mix(1.0,0.35+0.65*ra(t/0.4),vao_ra),1.0),o);
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+3.0),z2=bam(i*5.1+1.0);float k=fract(z2.x+t),gg=(i*0.618+0.1*z.x)*PI2;vec2 c=vec2(cos(gg),sin(gg)*nghieng)*R*(0.85+(tam_tia-1.0)*0.7*k*step(tuong,0.5))-vec2(0.0,(10.0+tuong)*k*z.y);s+=dom(p-c,1.0+1.2*z2.y)*sin(k*3.1416);}s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
