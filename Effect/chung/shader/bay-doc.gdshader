shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bẫy độc nằm trên đất: rễ gai ngoằn ngoèo tỏa quanh, khí độc bốc nhẹ, vật bẫy ở giữa. Tắt "Hiện rồi tắt" thì giữ nguyên hình.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(0.0, 140.0, 1) = 50.0; // Chiều cao vật
uniform float nang_vat : hint_range(-40.0, 80.0, 1) = 10.0; // Nâng vật
uniform float ban_kinh : hint_range(20.0, 130.0, 1) = 60.0; // Bán kính rễ
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.6; // Độ nghiêng
uniform float so_re : hint_range(0.0, 20.0, 1) = 14.0; // Số rễ
uniform float day_re : hint_range(0.5, 8.0, 0.1) = 3.0; // Rễ dày
uniform float khi_doc : hint_range(0.0, 1.5, 0.01) = 0.8; // Khí độc
uniform float mach_sang : hint_range(0.0, 1.5, 0.01) = 0.8; // Mạch sáng chạy trong rễ
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.26, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.26, 0.78, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.72); // Màu sáng
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.40+loe,0.0,1.0));c=mix(c,sang,ria*0.5);return vec4(c*a,a*0.95);
}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.12,0.70),vao_ra),R=ban_kinh,r=length(d);vec4 o=vec4(0.0);
	float n=texture(nhieu,d*0.0095+vong(0.045)).r*0.6+texture(nhieu,d*0.023-vong(0.05)+0.4).r*0.4;
	o=mem((1.0-smoothstep(R*0.25,R*1.05,r+(n-0.5)*R*0.55))*(0.35+0.95*n)*khi_doc,toi,mix(toi,giua,0.7),giua,0.72);
	for(float i=0.0;i<20.0;i+=1.0){if(i>=so_re)break;
		vec2 z=bam(i*4.3+hat_giong+2.0),z2=bam(i*2.7+11.0);float g=(i+0.7*z.x)/so_re*PI2;vec2 u=vec2(cos(g),sin(g));float l=dot(d,u),den=R*(0.62+0.38*z.y),h=clamp(l/den,0.0,1.0),lan=sin(l*0.11+z2.x*6.28)*R*0.055+sin(l*0.27+z2.y*6.28)*R*0.022,ng=dot(d,vec2(-u.y,u.x))-lan*smoothstep(0.0,0.3,h),trong=step(0.0,l)*step(l,den);
		float re=abs(fract(l/(R*0.23)+z2.x)-0.5)*2.0,w=day_re*pow(1.0-h,0.8)*(0.75+0.25*re)+0.25,a=(1.0-smoothstep(w-0.6,w+0.7,abs(ng)))*trong,qg=exp(-ng*ng/(w*w*2.5+7.0))*trong*(1.0-h*0.6);
		// gai nhỏ mọc so le hai bên rễ
		float x=fract(l/(R*0.23)+z2.x)-0.5,ben=mod(floor(l/(R*0.23)+z2.x),2.0)*2.0-1.0,gn=ng*ben-w*0.6,gw=(1.0-clamp(gn/(day_re*1.9),0.0,1.0))*day_re*0.62,ga=(1.0-smoothstep(gw-0.5,gw+0.6,abs(x*R*0.23-gn*0.5)))*step(0.0,gn)*step(gn,day_re*1.9)*trong*(1.0-smoothstep(0.75,0.95,h));
		o=tren(mem(qg*0.75,toi,giua,sang,0.5),o);a=max(a,ga);float kh=clamp(0.5-ng/(w*2.2),0.0,1.0),pu=exp(-pow((h-fract(t+z.x))*7.0,2.0))*mach_sang*sin(fract(t+z.x)*3.1416);
		vec3 c=mix(mix(toi,giua,0.25+0.75*kh),sang,clamp(smoothstep(0.65,1.0,kh)*0.55+pu*0.8,0.0,1.0));o=tren(vec4(c*a,a*0.92),o);}
	if(cao_vat>0.0){vec2 ts=vec2(textureSize(vat,0)),co_=vec2(cao_vat*ts.x/ts.y,cao_vat),q=p+vec2(0.0,nang_vat);float hq=exp(-dot(q,q)/(cao_vat*cao_vat*0.30));o=tren(mem(hq*(0.75+0.15*sin(t*PI2)),toi,giua,sang,0.6),o);
		o=tren(ve_vat(q,co_,0.45*exp(-pow((q.x/co_.x+q.y/co_.y-mix(-1.4,1.4,t))*3.2,2.0))),o);
		float f=exp(-pow((q.y-cao_vat*0.42)/(cao_vat*0.16),2.0))*(1.0-smoothstep(co_.x*0.35,co_.x*0.7,abs(q.x)))*(0.4+0.8*n);o=tren(mem(f*khi_doc*0.8,toi,mix(toi,giua,0.8),giua,0.7),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*7.3+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),g=i*2.39996;s+=dom(p-vec2(cos(g),sin(g)*nghieng)*R*sqrt((i+0.5)/18.0)+vec2(0.0,k*(18.0+26.0*z.y)),1.0+1.3*z2.y)*sin(k*3.1416);}s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.68));}
	COLOR=cuoi(o*env)*COLOR.a;
}
