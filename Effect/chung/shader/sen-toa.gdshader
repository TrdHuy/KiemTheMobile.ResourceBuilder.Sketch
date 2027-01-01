shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vật nở trong mờ (đóa sen) nằm giữa vòng ấn trên đất, có cột sáng và tia đứng. Tắt "Hiện rồi tắt" để lặp.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(20.0, 180.0, 1) = 92.0; // Chiều cao vật
uniform float do_ro : hint_range(0.2, 1.0, 0.01) = 0.85; // Độ rõ của vật
uniform float nhip : hint_range(0.0, 0.12, 0.01) = 0.03; // Nhịp thở
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 56.0; // Bán kính vòng ấn
uniform float nghieng : hint_range(0.25, 1.0, 0.01) = 0.55; // Độ nghiêng
uniform float ha_vong : hint_range(0.0, 120.0, 1) = 20.0; // Vòng ấn thấp hơn tâm
uniform float vong_an : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng ấn
uniform float so_vach : hint_range(8.0, 48.0, 1) = 24.0; // Số vạch vòng ấn
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Cột sáng
uniform float tia_dung : hint_range(0.0, 2.0, 0.01) = 0.0; // Tia đứng
uniform float cao_cot : hint_range(20.0, 200.0, 1) = 120.0; // Chiều cao cột
uniform float so_nan : hint_range(0.0, 24.0, 1) = 0.0; // Số nan sáng sau vật
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.71, 0.47, 0.17); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.80, 0.58); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.98, 0.93); // Màu sáng
uniform vec3 mau_vong : source_color = vec3(0.88, 0.69, 0.24); // Màu vòng ấn
group_uniforms;

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV);float env=mix(1.0,bien(0.10,0.66),vao_ra),no=mix(1.0+nhip*sin(t*PI2),0.35+0.65*ra(t/0.42),vao_ra);vec4 o=vec4(0.0);vec2 q=(p-vec2(0.0,ha_vong))/vec2(1.0,nghieng);float R=ban_kinh*mix(1.0,0.5+0.5*ra(t/0.35),vao_ra),r=length(q)/R,g=atan(q.y,q.x);vec3 v0=mau_vong*0.42,v2=mix(mau_vong,vec3(1.0),0.6);
	if(vong_an>0.0){float n=texture(nhieu,vec2(g*0.4775+t,r*0.4)).r;o=quang((1.0-smoothstep(0.75,1.10,r))*(0.30+0.35*n+0.25*smoothstep(0.4,0.95,r))*vong_an,v0,mau_vong,v2,0.52);
		float d=min(min(abs(r-1.0),abs(r-0.80)),abs(r-0.55))*R*0.75;o=tren(net_sang(d,0.6,v0,mau_vong,v2,0.9)*min(vong_an,1.0),o);float a=abs(fract((g/PI2+t/so_vach)*so_vach)-0.5)*2.0,e=(1.0-smoothstep(0.30,0.55,a))*smoothstep(0.82,0.85,r)*(1.0-smoothstep(0.95,0.98,r));o=tren(quang(e*0.85*vong_an,v0,mau_vong,v2,0.75),o);}
	if(cot_sang>0.0){float w=cao_vat*0.32,x=p.x/w,h=(ha_vong*0.4-p.y)/(cao_cot*mix(1.0,ra(t/0.3),vao_ra)),v=texture(nhieu,vec2(p.x*0.024,0.3+t)).r;float e=(1.0-smoothstep(0.70,1.02,abs(x)))*smoothstep(-0.02,0.06,h)*pow(max(1.0-h,0.0),0.9)*(0.5+0.8*smoothstep(0.35,0.7,v));o=tren(quang(e*cot_sang,toi,giua,sang,0.66),o);}
	vec2 ts=vec2(textureSize(vat,0)),co_=vec2(cao_vat*ts.x/ts.y,cao_vat)*no,w=p-vec2(0.0,cao_vat*0.5*(1.0-no)*0.7);float hq=exp(-dot(w/co_,w/co_)*4.2)*hao_quang;o=tren(quang(hq*0.62,toi,giua,sang,0.5),o);
	if(so_nan>0.0){float rr=length(w)/cao_vat,a=abs(fract(atan(w.y,w.x)/PI2*so_nan+t+0.5)-0.5)/so_nan*PI2*rr*cao_vat,e=exp(-a*a/(5.0+0.0006*cao_vat*cao_vat))*smoothstep(0.30,0.48,rr)*(1.0-smoothstep(0.55,0.80,rr))*smoothstep(0.35,0.05,w.y/cao_vat);o=tren(quang(e*0.9,toi,giua,sang,0.60),o);}
	float tan=mix(0.0,muot(0.60,1.0,t),vao_ra);o=tren(ve_vat(w,co_,0.40*exp(-pow((length(w/co_)*2.0-mix(-0.5,2.0,t))*3.0,2.0)))*do_ro*(1.0-0.8*tan),o);
	float l=exp(-dot(w-vec2(0.0,cao_vat*0.05),w-vec2(0.0,cao_vat*0.05))/(cao_vat*cao_vat*0.028))*hao_quang*0.55*(1.0-tan);l=min(l,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*l,l*0.6));
	if(tia_dung>0.0){float s=0.0;for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0);float k=fract(z.y+t),X=(z.x-0.5)*cao_vat*0.95,y=(p.y+k*cao_cot*0.9)/(cao_cot*0.30);s+=exp(-pow((p.x-X)/1.1,2.0))*exp(-y*y*2.0)*sin(k*3.1416);}s=min(s*tia_dung,1.0);o=tren(vec4(mix(giua,sang,0.6)*s,s*0.9),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t);s+=sao4(p-vec2((z.x-0.5)*R*1.8,(z.y-0.3)*R*nghieng*1.2-k*40.0),0.5+0.6*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
