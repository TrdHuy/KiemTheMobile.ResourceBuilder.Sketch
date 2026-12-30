shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hoa khí nhiều cánh lồng nhau quay quanh tâm, có thể nâng lên trên một vòng mây dưới đất. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 60.0; // Bán kính hoa
uniform float so_canh : hint_range(3.0, 12.0, 1) = 7.0; // Số cánh
uniform float canh_ho : hint_range(0.0, 1.0, 0.01) = 0.5; // Cánh hở, 0 là vòng kín
uniform float day_canh : hint_range(0.5, 8.0, 0.1) = 2.0; // Nét cánh dày
uniform float mang : hint_range(0.0, 1.5, 0.01) = 0.6; // Màng cánh
uniform float so_buoc : hint_range(0.0, 8.0, 1) = 2.0; // Số cánh quay qua mỗi lượt
uniform float nang : hint_range(0.0, 150.0, 1) = 0.0; // Nâng hoa lên
uniform float loi_chop : hint_range(0.0, 2.0, 0.01) = 0.6; // Lõi chớp
uniform float vong_may : hint_range(0.0, 1.5, 0.01) = 0.0; // Vòng mây dưới đất
uniform float ban_kinh_may : hint_range(20.0, 120.0, 1) = 70.0; // Bán kính vòng mây
uniform float than_noi : hint_range(0.0, 1.5, 0.01) = 0.0; // Dải nối hoa với đất
uniform float manh_vo : hint_range(0.0, 2.0, 0.01) = 0.6; // Mảnh vỡ
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.14, 0.12, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.34, 0.50, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 0.90, 1.0); // Màu sáng
uniform vec3 mau_hai : source_color = vec3(0.72, 0.44, 0.96); // Màu thứ hai
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.14,0.66),vao_ra),no=mix(1.0,0.30+0.70*ra(t/0.5),vao_ra),tan=mix(0.0,muot(0.55,1.0,t),vao_ra);vec4 o=vec4(0.0);
	if(vong_may>0.0){vec2 d=p/vec2(1.0,0.58);float r=length(d),g=atan(d.y,d.x),R=ban_kinh_may*mix(1.0,0.5+0.5*ra(t/0.4),vao_ra),n=texture(nhieu,d*0.0085+vong(0.05)).r*0.6+texture(nhieu,d*0.021-vong(0.05)+0.3).r*0.4,b=(r-R*0.72+(n-0.5)*R*0.45)/(R*0.30);
		o=mem((exp(-b*b)*(0.35+0.95*n)+0.22*(1.0-smoothstep(R*0.5,R,r)))*vong_may*0.8,toi,mix(toi,giua,0.8),giua,0.62);
		float a=abs(fract(g/PI2*24.0+t+0.5)-0.5),k=(1.0-smoothstep(0.24,0.32,a))*(1.0-smoothstep(1.2,2.4,abs(r-R*0.78)));o=tren(vec4(mix(giua,sang,0.7),0.9)*k*min(vong_may,1.0)*0.75,o);o=tren(net_sang(abs(r-R*0.70),0.8,toi,giua,sang,0.8)*min(vong_may,1.0),o);o=tren(net_sang(abs(r-R*0.86),0.8,toi,giua,sang,0.6)*min(vong_may,1.0),o);}
	if(than_noi>0.0){float h=clamp(-p.y/max(nang,1.0),0.0,1.0);for(float i=0.0;i<4.0;i+=1.0){float x=sin(h*4.2+i*1.5708-t*PI2)*ban_kinh*0.34*(0.5+0.8*abs(h-0.5)),c=cos(h*4.2+i*1.5708-t*PI2);o=tren(net_sang(abs(p.x-x)*0.85,0.9,toi,mau_hai,sang,0.9)*than_noi*smoothstep(-0.02,0.12,-p.y/max(nang,1.0))*(1.0-smoothstep(0.80,1.0,-p.y/max(nang,1.0)))*(0.6+0.4*c),o);}}
	vec2 q=p+vec2(0.0,nang);float R=ban_kinh*no,r=length(q),n0=texture(nhieu,q*0.012+vong(0.06)).r;
	o=tren(mem((1.0-smoothstep(R*0.3,R*1.15,r))*(0.25+0.75*n0)*mang,toi,mix(toi,giua,0.7),giua,0.50),o);
	for(float i=0.0;i<12.0;i+=1.0){if(i>=so_canh)break;float a=(i+t*so_buoc)/so_canh*PI2;vec2 c=vec2(cos(a),sin(a))*R*0.5,w=q-c;float rw=length(w),g=fract((atan(w.y,w.x)-a)/PI2),s=mix(1.0,smoothstep(0.02,0.42,g)*(1.0-smoothstep(0.50,0.60,g)),canh_ho),ph=0.5+0.5*sin(i*2.4),da=day_canh*(0.45+0.75*s);
		vec3 m=mix(giua,mau_hai,ph*0.75);float v=(1.0-smoothstep(R*0.5-1.0,R*0.5+0.5,rw))*smoothstep(0.35,1.0,rw/(R*0.5))*s;o=tren(mem(v*mang*0.62,toi,m,sang,0.42),o);
		o=tren(net_sang(abs(rw-R*0.5),da,toi,m,sang,1.0)*s*(1.0-0.75*tan),o);o=tren(net_sang(abs(rw-R*0.41),0.6,toi,m,sang,0.55)*s*(1.0-tan),o);}
	if(loi_chop>0.0){float l=exp(-r*r/(R*R*0.07))*loi_chop*mix(0.8+0.1*sin(t*PI2),1.0-muot(0.15,0.60,t),vao_ra),g=atan(q.y,q.x),na=texture(nhieu,vec2(g*0.95493,0.4)).r,tia=exp(-r/(R*0.30))*smoothstep(0.45,0.70,na)*loi_chop*(1.0-tan)*mix(0.5,1.0-muot(0.2,0.55,t),vao_ra);l=min(l+tia,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*l,l*0.82),o);}
	if(manh_vo>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong*5.0),z2=bam(i*4.3+6.0);float k=mix(fract(z2.x+t),t,vao_ra),gg=(i*0.618+0.1*z.x)*PI2+k*0.7,xa=ban_kinh*(0.45+0.60*z.y)*mix(0.7+0.4*k,ra(k/0.7),vao_ra);vec2 u=vec2(cos(gg),sin(gg)),e=q-u*xa;e=vec2(dot(e,u),dot(e,vec2(-u.y,u.x))*0.5);s+=dom(e,1.1+1.5*z2.x)*mix(sin(k*3.1416),1.0-muot(0.5+0.35*z2.y,1.0,k),vao_ra);}s=min(s*manh_vo,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.35)*s,s*0.72));}
	COLOR=cuoi(o*env)*COLOR.a;
}
