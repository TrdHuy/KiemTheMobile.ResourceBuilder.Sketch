shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Ám khí xoay tròn tại chỗ: vật quay tít có bóng mờ kéo theo, quầng độc và vành gió. Giữ nguyên hình ở khung cuối.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_vat : hint_range(16.0, 160.0, 1) = 44.0; // Cỡ vật
uniform float goc_quay : hint_range(-1440.0, 1440.0, 60) = 360.0; // Góc quay một lượt
uniform float bong_mo : hint_range(0.0, 1.0, 0.01) = 0.6; // Bóng mờ
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float vanh_gio : hint_range(0.0, 1.5, 0.01) = 0.8; // Vành gió
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.6; // Bụi sáng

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
	vec2 p=diem(UV);float r=length(p),R=co_vat*0.5,g=t*goc_quay*PI2/360.0,ch=sign(goc_quay+0.001);vec4 o=vec4(0.0);vec2 ts=vec2(textureSize(vat,0)),co_=vec2(co_vat,co_vat*ts.y/ts.x);
	o=mem(exp(-r*r/(R*R*1.15))*hao_quang*0.95,toi,giua,sang,0.62);
	if(vanh_gio>0.0)for(float i=0.0;i<3.0;i+=1.0){float s=fract((atan(p.y,p.x)-g)*ch/PI2+i/3.0),b=(r-R*(1.02+0.05*s))/(0.7+R*0.09*s),e=exp(-b*b)*smoothstep(0.35,0.95,s)*(1.0-smoothstep(0.96,1.0,s));o=tren(mem(e*vanh_gio*1.2,toi,giua,sang,0.85),o);}
	for(float i=3.0;i>0.0;i-=1.0)o=tren(ve_vat(xoay(-(g-ch*0.24*i))*p,co_,0.0)*bong_mo*(0.52-0.14*i),o);
	o=tren(ve_vat(xoay(-g)*p,co_,0.15),o);
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<10.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float k=fract(z.x+t),gg=i*2.39996+g*0.3;s+=dom(p-vec2(cos(gg),sin(gg))*R*(0.7+0.75*k),0.9+1.1*z2.y)*sin(k*3.1416);}s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(net_chung(o,0.0,1.0,0.0))*COLOR.a;
}
